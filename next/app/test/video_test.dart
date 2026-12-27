// The video of a set on the real core: added, played, a part of it chosen, given away and
// deleted. The player and the files are stand-ins.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/me/data_screen.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/features/video/compare_screen.dart';
import 'package:fittin/features/video/drawing.dart';
import 'package:fittin/features/video/set_clips.dart';
import 'package:fittin/features/video/video_screen.dart';
import 'package:fittin/features/video/video_strings.dart';
import 'package:fittin/platform/clips.dart';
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

  /// Taps on shares of the picture.
  Future<void> drawOn(List<(double, double)> points) async {
    final picture = tester.getRect(find.byKey(const Key('video-draw-on')));
    for (final (x, y) in points) {
      await tester.tapAt(picture.topLeft + Offset(x * picture.width, y * picture.height));
      await settle();
    }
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
    await app.tap(find.byKey(const Key('video-speed')));
    expect(player.speed, 0.5);
    // Where it is stopped, the part begins; the file stays whole.
    await app.tap(find.byKey(const Key('video-part')));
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
    // A computer has no camera to offer.
    app.phone.clips
      ..hasCamera = false
      ..next = null;
    await app.tap(find.byKey(const Key('set-video')));
    // The sheet is as high as its lines.
    final sheet = find.ancestor(
      of: find.byKey(const Key('video-gallery')),
      matching: find.byType(SheetFrame),
    );
    expect(tester.getSize(sheet.first).height, lessThan(300));
    expect(find.byKey(const Key('video-camera')), findsNothing);
    await app.tap(find.byKey(const Key('video-gallery')));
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

  testWidgets('a moment is written on and drawn on, and the angle is measured', (tester) async {
    final app = await Harness.start(tester);
    final (:workout, :set) = await app.toRecord();
    await app.add(set);
    await app.tap(find.byKey(const Key('set-video')));
    final player = app.phone.players.all.last;
    await player.seek(const Duration(milliseconds: 3500));
    await app.settle();
    await app.tap(find.byKey(const Key('video-draw')));
    PrimaryButton save() => tester.widget(find.byKey(const Key('video-draw-save')));
    await app.drawOn([(0.2, 0.5)]);
    expect(save().onPressed, isNull, reason: 'a point is no line');
    await app.drawOn([(0.6, 0.5), (0.6, 0.9)]);
    // The picture is 9 by 16, so the corner at a side and a height is a right one.
    ClipDrawing drawing() => tester.widget(find.byType(ClipDrawing));
    expect(drawing().angle, 90);
    // A fourth point is nothing; a finger on the first one moves it.
    await app.drawOn([(0.2, 0.1)]);
    expect(drawing().points, hasLength(3));
    final picture = tester.getRect(find.byKey(const Key('video-draw-on')));
    await tester.dragFrom(
      picture.topLeft + Offset(0.2 * picture.width, 0.5 * picture.height),
      Offset(0.4 * picture.width, -0.4 * picture.height),
    );
    await app.settle();
    expect(drawing().angle, 180);
    await app.tap(find.byKey(const Key('video-undo')));
    expect((drawing().points.length, drawing().angle), (2, null));
    await app.tap(find.byKey(const Key('video-draw-save')));
    var note = (await app.clips(workout)).single.notes.single;
    expect((note.at, note.text, note.points.length), (3.5, '', 2));

    // Words at the same moment are one note with the drawing.
    await app.tap(find.byKey(const Key('video-write')));
    await tester.enterText(find.byKey(const Key('video-words')), 'Knees in');
    await app.tap(find.byKey(const Key('video-words-save')));
    note = (await app.clips(workout)).single.notes.single;
    expect((note.text, note.points.length), ('Knees in', 2));
    expect(find.text('Knees in'), findsOneWidget);

    // Another moment, and back to the first.
    await player.seek(const Duration(seconds: 1));
    await app.tap(find.byKey(const Key('video-frame-on')));
    expect(find.text('Knees in'), findsNothing);
    await app.tap(find.byKey(const Key('video-write')));
    await tester.enterText(find.byKey(const Key('video-words')), 'Up');
    await app.tap(find.byKey(const Key('video-words-save')));
    expect((await app.clips(workout)).single.notes.map((note) => note.text), ['Up', 'Knees in']);
    await app.tap(find.byKey(const Key('video-note-1')));
    expect(player.position, const Duration(milliseconds: 3500));
    expect(find.text('Knees in'), findsOneWidget);
    expect(drawing().points, hasLength(2));
    await app.tap(find.byKey(const Key('video-note-1')));
    await app.tapText(app.w.deleteNote);
    expect((await app.clips(workout)).single.notes.single.text, 'Up');
    // The part to play is another matter, and leaves the notes alone.
    await app.tap(find.byKey(const Key('video-part')));
    await app.tap(find.byKey(const Key('video-start-here')));
    final clip = (await app.clips(workout)).single;
    expect((clip.from, clip.notes.length), (3.5, 1));
  });

  testWidgets('a set plays beside another video, from the same moment', (tester) async {
    final app = await Harness.start(tester);
    final (workout: _, :set) = await app.toRecord();
    await app.add(set);
    await app.tap(find.byKey(const Key('set-video')));
    app.phone.clips.next = const PickedClip(name: 'b.mp4', bytes: 9, path: '/tmp/b.mp4');
    await app.tap(find.byKey(const Key('video-compare')));
    expect(find.byType(CompareScreen), findsOneWidget);
    final [mine, other] = app.phone.players.all.sublist(app.phone.players.all.length - 2);
    expect((mine.muted, other.muted), (false, true));
    await tester.tapAt(tester.getCenter(find.byKey(const Key('compare-bar-1'))));
    await app.settle();
    final began = other.position;
    expect((mine.position, began > Duration.zero), (Duration.zero, true));
    await app.tap(find.byKey(const Key('compare-play')));
    expect((mine.playing, other.playing), (true, true));
    await app.tap(find.byKey(const Key('compare-speed')));
    expect((mine.speed, other.speed), (0.5, 0.5));
    await mine.seek(const Duration(seconds: 2));
    await app.tap(find.byKey(const Key('compare-frame-on')));
    expect((mine.playing, other.playing), (false, false));
    expect(mine.position.inMilliseconds, 2034);
    await app.tap(find.byKey(const Key('compare-again')));
    expect((mine.position, other.position), (Duration.zero, began));
    // The other one is not kept.
    await app.tap(find.byKey(const Key('compare-back')));
    expect(app.phone.clips.dropped, ['/tmp/b.mp4']);
    expect(app.phone.clips.files, hasLength(1));
    app.phone.players.broken = true;
    await app.tap(find.byKey(const Key('video-compare')));
    expect(find.text(app.w.cannotAdd), findsOneWidget);
  });

  testWidgets('a file brings a video and its notes back to its set, once', (tester) async {
    final app = await Harness.start(tester);
    final (:workout, :set) = await app.toRecord();
    app.phone.clips.next = const PickedClip(name: 'a.mp4', bytes: 3000, path: '/tmp/a.mp4');
    await app.add(set);
    await app.tap(find.byKey(const Key('set-video')));
    await app.tap(find.byKey(const Key('video-write')));
    await tester.enterText(find.byKey(const Key('video-words')), 'Knees in');
    await app.tap(find.byKey(const Key('video-words-save')));
    final clip = (await app.clips(workout)).single;
    await app.tap(find.byKey(const Key('video-menu')));
    await app.tapText(app.w.pack);
    expect(app.phone.clips.given, isEmpty, reason: 'it says first what is in the file');
    await app.tapText(app.w.packYes);
    expect(app.phone.clips.given, ['fittin-videos.fittinclip']);

    await app.tap(find.byKey(const Key('video-menu')));
    await app.tapText(app.w.delete);
    await app.tapText(app.w.deleteYes);
    expect(await app.clips(workout), isEmpty);
    await app.tap(find.byKey(const Key('set-video')));
    await app.tap(find.byKey(const Key('video-file')));
    expect(await app.clips(workout), [clip]);
    expect(app.phone.clips.files[clip.file]!.bytes, 3000);

    // The page about the data: all of them, and one that is there already.
    Navigator.of(tester.element(find.byKey(const Key('set-video')))).pop();
    await app.settle();
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(MaterialPageRoute<void>(builder: (_) => const DataScreen())),
    );
    await app.settle();
    await app.tap(find.byKey(const Key('data-videos')));
    expect(find.textContaining('1 video on this device'), findsOneWidget);
    await app.tap(find.byKey(const Key('videos-back-up')));
    expect(app.phone.clips.given, hasLength(2));
    await app.tap(find.byKey(const Key('data-videos')));
    await app.tap(find.byKey(const Key('videos-bring-back')));
    expect(find.text('1 video was there already'), findsOneWidget);
    expect(app.phone.clips.files, hasLength(1));
    app.phone.clips.pack = Uint8List.fromList([1, 2, 3]);
    await app.tap(find.byKey(const Key('data-videos')));
    await app.tap(find.byKey(const Key('videos-bring-back')));
    expect(find.text(app.w.noPack), findsOneWidget);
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
        await app.tap(find.byKey(const Key('video-part')));
        await app.tap(find.byKey(const Key('video-start-here')));
        await expectLater(tester, targets);
        await app.tap(find.byKey(const Key('video-part')));
        await app.tap(find.byKey(const Key('video-draw')));
        await app.drawOn([(0.3, 0.2), (0.3, 0.6), (0.8, 0.6)]);
        await expectLater(tester, targets);
        await app.tap(find.byKey(const Key('video-draw-save')));
        await app.tap(find.byKey(const Key('video-write')));
        await tester.enterText(find.byKey(const Key('video-words')), 'Hips first');
        await app.tap(find.byKey(const Key('video-words-save')));
        await expectLater(tester, targets);
        expect(
          tester.getSize(find.byKey(const Key('video-picture'))).height,
          greaterThan(size.width < 360 ? 140 : 300),
        );
        final play = tester.getRect(find.byKey(const Key('video-bar')));
        expect(play.left, greaterThanOrEqualTo(Space.side(size.width) - 0.1));
        await app.tap(find.byKey(const Key('video-compare')));
        await expectLater(tester, targets);
        expect(tester.getRect(find.byKey(const Key('compare-bar-1'))).right, lessThan(size.width));
      });
    }
  }
}
