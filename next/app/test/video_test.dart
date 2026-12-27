// The video of a set on the real core: added, played, a part of it chosen, given away and
// deleted. The player and the files are stand-ins.
@TestOn('vm')
library;

import 'dart:async';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/features/video/set_clips.dart';
import 'package:fittin/features/video/video_screen.dart';
import 'package:fittin/features/video/video_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  VideoStrings get w => VideoStrings(state.s);

  Future<List<SetClip>> clips(String workout) async =>
      (await tester.runAsync(() => core.setClips(workout)))!;

  /// A finished workout, on its record. Its first work set.
  Future<({String workout, String set})> toRecord() async {
    await startProgram();
    final view = await finishDay();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => SummaryScreen(workoutId: view.id, initial: view),
        ),
      ),
    );
    await settle();
    final set = view.entries.first.sets.firstWhere((set) => set.role is RoleWork);
    return (workout: view.id, set: set.id);
  }

  Future<void> toVideoRow(String set) async {
    await tap(find.byKey(Key('set-$set')));
    await show(find.byKey(const Key('set-video')));
  }

  Future<void> add(String set) async {
    await toVideoRow(set);
    await tap(find.byKey(const Key('set-video')));
    await tap(find.byKey(const Key('video-camera')));
  }
}

void main() {
  setUpAll(loadFonts);

  test('a place in a video is said to a tenth of a second', () {
    expect(placeText(const Duration(milliseconds: 7460)), '0:07.4');
    expect(placeText(const Duration(minutes: 2, seconds: 5)), '2:05.0');
  });

  testWidgets('a video is recorded for a set, played, marked and deleted', (tester) async {
    final app = await Harness.start(tester);
    final (:workout, :set) = await app.toRecord();
    expect(find.byKey(Key('video-$set')), findsNothing);
    await app.add(set);
    final files = app.phone.clips;
    expect(files.asked, [true]);
    var clip = (await app.clips(workout)).single;
    expect((clip.set, clip.seconds, clip.bytes), (set, 21, 4200000));
    expect(files.files.keys, [clip.file]);
    expect(clip.file, endsWith('.mov'));
    expect(find.text('0:21'), findsWidgets);

    await app.tap(find.byKey(const Key('set-video')));
    final player = app.phone.players.all.last;
    await app.tap(find.byKey(const Key('video-play')));
    expect(player.playing, isTrue);
    await app.tap(find.text('½×'));
    expect(player.speed, 0.5);
    // Where it is stopped, the part begins; the file stays whole.
    await player.seek(const Duration(seconds: 3));
    await app.settle();
    await app.tap(find.byKey(const Key('video-frame-on')));
    expect((player.playing, player.position.inMilliseconds), (false, 3034));
    await app.tap(find.byKey(const Key('video-frame-back')));
    await app.tap(find.byKey(const Key('video-start-here')));
    await player.seek(const Duration(seconds: 15));
    await app.tap(find.byKey(const Key('video-end-here')));
    clip = (await app.clips(workout)).single;
    expect((clip.from, clip.to, clip.seconds), (3, 15, 21));
    // It stops at the end of the part, and begins at its start again.
    await player.play();
    await player.seek(const Duration(seconds: 15));
    await app.settle();
    expect(player.playing, isFalse);
    await app.tap(find.byKey(const Key('video-play')));
    expect((player.playing, player.position), (true, const Duration(seconds: 3)));
    // A finger on the bar.
    await tester.tapAt(tester.getCenter(find.byKey(const Key('video-bar'))));
    await app.settle();
    expect(player.position.inMilliseconds, closeTo(10500, 100));
    await app.tap(find.byKey(const Key('video-whole')));
    expect((await app.clips(workout)).single.from, isNull);

    // A copy only after a warning.
    await app.tap(find.byKey(const Key('video-menu')));
    await app.tapText(app.w.share);
    expect(find.text(app.w.shareBody), findsOneWidget);
    expect(files.given, isEmpty);
    await app.tapText(app.w.shareYes);
    expect(files.given, ['fittin-set.mov']);

    await app.tap(find.byKey(const Key('video-menu')));
    await app.tapText(app.w.delete);
    await app.tapText(app.w.deleteYes);
    expect(await app.clips(workout), isEmpty);
    expect(files.files, isEmpty);
    expect(find.text(app.w.add), findsOneWidget);
    expect(player.closed, isTrue);
  });

  testWidgets('the record shows a still on the set, and it opens the player', (tester) async {
    final app = await Harness.start(tester);
    final (:workout, :set) = await app.toRecord();
    await app.add(set);
    await tester.tapAt(const Offset(20, 10));
    await app.settle();
    await app.tap(find.byKey(Key('video-$set')));
    expect(find.byType(VideoScreen), findsOneWidget);
    // The file is gone, as after a clean-up of the phone: it says so and can be deleted.
    await app.state.navigator.currentState!.maybePop();
    await app.settle();
    app.phone.clips.files.clear();
    await app.tap(find.byKey(Key('video-$set')));
    expect(find.text(app.w.gone), findsOneWidget);
    await app.tap(find.byKey(const Key('video-menu')));
    expect(find.text(app.w.share), findsNothing);
    await app.tapText(app.w.delete);
    await app.tapText(app.w.deleteYes);
    expect(await app.clips(workout), isEmpty);
    expect(find.byKey(Key('video-$set')), findsNothing);
  });

  testWidgets('a refused camera, a file that is no video, and a change of mind', (tester) async {
    final app = await Harness.start(tester);
    final (:workout, :set) = await app.toRecord();
    app.phone.clips.denied = true;
    await app.add(set);
    expect(find.text(app.w.cameraDenied), findsOneWidget);
    app.phone.clips.denied = false;
    app.phone.players.broken = true;
    await app.tap(find.byKey(const Key('set-video')));
    await app.tap(find.byKey(const Key('video-gallery')));
    expect(app.phone.clips.asked, [true, false]);
    expect(find.text(app.w.cannotAdd), findsOneWidget);
    expect(app.phone.clips.files, isEmpty, reason: 'no file is left behind');
    // A browser on a computer goes to the files at once.
    app.phone.clips
      ..hasCamera = false
      ..next = null;
    await app.tap(find.byKey(const Key('set-video')));
    expect(app.phone.clips.asked.last, isFalse);
    expect(await app.clips(workout), isEmpty);
  });

  testWidgets('in a session the video belongs to the set just done', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.tap(find.byKey(const Key('start-day')));
    final workout = (await tester.runAsync(app.core.home))!.open.single.id;
    final view = (await tester.runAsync(() => app.core.workout(workout)))!;
    final set = view.entries.first.sets.firstWhere((set) => set.role is RoleWork).id;
    app.session.pick(set);
    await app.settle();
    await app.tap(find.byKey(const Key('done')));
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tap(find.byKey(const Key('set-video')));
    await app.tap(find.byKey(const Key('video-gallery')));
    expect((await app.clips(workout)).single.set, set);
    await app.tap(find.byKey(const Key('set-video')));
    expect(find.byType(VideoScreen), findsOneWidget);
    // Deleting everything takes the files too.
    await tester.runAsync(app.state.erased);
    expect(app.phone.clips.files, isEmpty);
  });

  for (final language in ['en', 'zh']) {
    for (final MapEntry(key: phone, value: size) in phones.entries) {
      testWidgets('the player fits, also with large text: $language, $phone', (tester) async {
        final app = await Harness.start(tester, language: language, size: size);
        tester.platformDispatcher.textScaleFactorTestValue = size.width < 360 ? 1.3 : 1;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final targets = meetsGuideline(androidTapTargetGuideline);
        final (workout: _, :set) = await app.toRecord();
        await app.add(set);
        await expectLater(tester, targets);
        await app.tap(find.byKey(const Key('set-video')));
        await app.phone.players.all.last.seek(const Duration(seconds: 5));
        await app.tap(find.byKey(const Key('video-start-here')));
        await expectLater(tester, targets);
        expect(
          tester.getSize(find.byKey(const Key('video-picture'))).height,
          greaterThan(size.width < 360 ? 90 : 300),
        );
        final play = tester.getRect(find.byKey(const Key('video-speed')));
        expect(play.left, greaterThanOrEqualTo(Space.side(size.width) - 0.1));
      });
    }
  }
}
