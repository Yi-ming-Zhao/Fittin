// The frame of the app: the tab bar, tabs that stay alive, less motion, wide screens, the
// type scale, and the empty, loading and error state of every page that reads something.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:fittin/app/format.dart';
import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/me/me_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// The real core, which refuses everything, or takes its time.
class _Moody implements CoreChannel {
  _Moody(this._real);

  final CoreChannel _real;
  bool refusing = false;
  Completer<void>? held;

  @override
  Future<Uint8List> send(Uint8List request) async {
    await held?.future;
    if (!refusing) return _real.send(request);
    return const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize();
  }

  @override
  Future<void> close() => _real.close();
}

extension on Harness {
  Finder key(String name) => find.byKey(Key(name));

  /// The labels that show in the tab bar.
  int get labels =>
      find.descendant(of: find.byType(FittinTabBar), matching: find.byType(Text)).evaluate().length;

  Rect get bar => tester.getRect(
    find.descendant(of: find.byType(FittinTabBar), matching: find.byType(GlassSurface)),
  );

  void cardio() => state.openBodyPage(BodyTabPage.cardio);
}

void main() {
  setUpAll(loadFonts);

  group('the tab bar', () {
    testWidgets('six tabs, 64 px tall, 12 px above the safe area; labels from 400 px', (
      tester,
    ) async {
      final app = await Harness.start(tester);
      for (final id in ['today', 'plans', 'ai', 'pr', 'body', 'me']) {
        expect(app.key('tab-$id'), findsOneWidget);
      }
      for (final (width, labels) in [(320.0, 1), (390.0, 1), (399.0, 1), (400.0, 6), (430.0, 6)]) {
        tester.view.physicalSize = Size(width, 844);
        await app.settle();
        expect(app.labels, labels, reason: '$width');
        expect(app.bar.height, 64);
        expect(app.bar.bottom, 844 - 12);
        expect(tester.getSize(app.key('tab-me')).width, greaterThanOrEqualTo(47.9));
      }
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      await app.settle();
      expect(app.bar.bottom, 844 - 34 - 12);
    });

    testWidgets('the capsule goes to the tab that is tapped', (tester) async {
      final app = await Harness.start(tester);
      Rect capsule() => tester.getRect(
        find
            .descendant(of: find.byType(FittinTabBar), matching: find.byType(AnimatedPositioned))
            .first,
      );
      for (final id in ['plans', 'me', 'today']) {
        await app.openTab(id);
        expect(
          capsule().center.dx,
          moreOrLessEquals(tester.getCenter(app.key('tab-$id')).dx, epsilon: 1),
          reason: id,
        );
      }
    });

    testWidgets('a tab is as it was left', (tester) async {
      final app = await Harness.start(tester);
      await app.openTab('plans');
      double offset() => tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .where((list) => list.position.axis == Axis.vertical)
          .first
          .position
          .pixels;
      final list = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).first;
      await tester.drag(list, const Offset(0, -400));
      await app.settle();
      final left = offset();
      expect(left, greaterThan(100));
      await app.openTab('body');
      await app.openTab('plans');
      expect(offset(), left);
    });
  });

  group('less motion', () {
    testWidgets('a change is there at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final app = await Harness.start(tester);
      await app.openTab('plans');
      await tester.tap(app.key('tab-me'));
      await tester.pump();
      final capsule = find
          .descendant(of: find.byType(FittinTabBar), matching: find.byType(AnimatedPositioned))
          .first;
      expect(tester.widget<AnimatedPositioned>(capsule).duration, Duration.zero);
      expect(
        tester.getCenter(capsule).dx,
        moreOrLessEquals(tester.getCenter(app.key('tab-me')).dx, epsilon: 1),
      );
      await app.settle();
    });

    test('everything that moves asks for it', () {
      final moves = RegExp(
        r'AnimationController\(|TweenAnimationBuilder|'
        r'Animated(Container|Positioned|Size|Opacity|Switcher|Scale)\(',
      );
      final asks = RegExp(r'Motion\.(of|off)\(|disableAnimationsOf\(');
      // The ring that fills while the lock is held is a clock, not an ornament.
      const clocks = {'record_screen.dart'};
      final silent = [
        for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
          if (file.path.endsWith('.dart') && !clocks.contains(file.uri.pathSegments.last))
            if (file.readAsStringSync() case final code
                when moves.hasMatch(code) && !asks.hasMatch(code))
              file.path,
      ];
      expect(silent, isEmpty);
    });
  });

  testWidgets('what only developers need is not in a release', (tester) async {
    expect(const MeScreen().developer, kDebugMode);
    final app = await Harness.start(tester, size: const Size(390, 3000));
    for (final developer in [true, false]) {
      app.state.navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => MeScreen(developer: developer)),
      );
      await app.settle(frames: const Duration(milliseconds: 800));
      expect(find.byKey(const Key('me-about')).hitTestable(), findsOneWidget);
      expect(
        find.text(app.t('designGallery')).hitTestable(),
        developer ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('a wide screen keeps the column of a phone', (tester) async {
    final app = await Harness.start(tester, size: const Size(840, 1000));
    for (final tab in ['today', 'plans', 'pr', 'body', 'me']) {
      await app.openTab(tab);
      for (final card in find.byType(FittinCard).hitTestable().evaluate()) {
        expect(card.size!.width, lessThanOrEqualTo(430), reason: tab);
      }
    }
  });

  test('one type scale: six sizes of text, three of numbers, whose digits are as wide', () {
    for (final palette in FittinPaletteRegistry.entries.values) {
      final type = FittinType.of(palette, language: 'en');
      final text = [type.display, type.title, type.heading, type.body, type.label, type.eyebrow];
      expect([for (final style in text) style.fontSize], [34, 26, 17, 15, 13, 11]);
      final numbers = [type.numHero, type.numStat, type.numInline];
      expect([for (final style in numbers) style.fontSize], [64, 30, 17]);
      for (final style in numbers) {
        expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
      }
    }
    expect(
      [
        for (final value in [100.0, 102.5, 1.25, 0.0]) number(value),
      ],
      ['100', '102.5', '1.25', '0'],
    );
  });

  group('the states of a page', () {
    // Every page that reads something: the tab it is on, and the row that opens it.
    const pages = <(String, String?)>[
      ('plans', null),
      ('ai', null),
      ('pr', null),
      ('body', null),
      ('cardio', null),
      ('me', null),
      ('me', 'me-gym'),
      ('me', 'me-exercises'),
      ('me', 'me-milestones'),
      ('me', 'me-backups'),
      ('me', 'me-data'),
      ('me', 'me-cardio'),
    ];

    for (final (tab, row) in pages) {
      testWidgets('${row ?? tab}: refused, waited for, and with nothing in it', (tester) async {
        late _Moody core;
        final app = await Harness.start(tester, wrap: (real) => core = _Moody(real));
        if (tab == 'cardio') app.cardio();
        final open = app.key(row ?? 'tab-${tab == 'cardio' ? 'body' : tab}');
        if (row != null) {
          await app.openTab(tab);
          await app.show(open);
          await Scrollable.ensureVisible(tester.element(open), alignment: 0.5);
          await tester.pump();
        }

        // Slow: something stands in for what comes.
        core.held = Completer();
        core.refusing = true;
        await tester.tap(open);
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(Skeleton), findsWidgets, reason: 'waiting: ${screenText()}');

        // Refused: the page says so and asks again.
        core.held!.complete();
        core.held = null;
        await app.settle();
        expect(find.byType(ErrorState), findsWidgets, reason: 'refused: ${screenText()}');
        core.refusing = false;
        await app.tap(
          find.descendant(of: find.byType(ErrorState), matching: find.text(app.t('retry'))).first,
        );
        await app.settle();
        expect(find.byType(ErrorState), findsNothing, reason: screenText());
        expect(find.byType(Skeleton), findsNothing, reason: screenText());

        // Nothing is known yet: no made-up zero.
        for (final zero in ['0 kg', '0\u00a0kg', '0 km', '0 lb']) {
          expect(find.text(zero, findRichText: true), findsNothing, reason: screenText());
        }
      });
    }
  });
}
