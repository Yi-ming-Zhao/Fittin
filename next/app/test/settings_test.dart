// The tab Me on the real core: what is set there is kept, changes the rest of the app, and
// can be taken back.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fittin/app/app.dart';
import 'package:fittin/app/format.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/app/licences.dart';
import 'package:fittin/app/splash.dart';
import 'package:fittin/app/state.dart';
import 'package:fittin/app/version.dart';
import 'package:fittin/bridge/channel.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/cardio/routes_screen.dart';
import 'package:fittin/features/me/backups_screen.dart';
import 'package:fittin/features/me/me_strings.dart';
import 'package:fittin/features/me/palette_editor_screen.dart';
import 'package:fittin/features/me/updates.dart';
import 'package:fittin/widgets/exercise_finder.dart';
import 'package:fittin/widgets/exercise_words.dart';
import 'package:fittin/widgets/finder_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_phone.dart' show onePixel;
import 'helpers.dart';

extension on Harness {
  String m(String key, [Map<String, Object?> values = const {}]) => state.s.ms(key, values);

  Future<T> ask<T>(Future<T> Function() action) async => (await tester.runAsync(action)) as T;

  Future<void> tapKey(String key) => tap(find.byKey(Key(key)));

  Future<void> back() async {
    await show(find.byKey(const Key('header-back')));
    await tap(find.byKey(const Key('header-back')).last);
    await settle(frames: const Duration(milliseconds: 800));
  }

  /// Opens a page of Me by the key of its row or card.
  Future<void> openMe(String key) async {
    await openTab('me');
    await show(find.byKey(Key(key)));
    await tapKey(key);
    await settle(frames: const Duration(milliseconds: 800));
  }

  Future<void> type(String key, String text) async {
    await show(find.byKey(Key(key)));
    await tester.enterText(find.byKey(Key(key)), text);
    // The search waits for the end of typing.
    await tester.pump(const Duration(milliseconds: 200));
    await settle();
  }

  Finder inSheet(Finder finder) => find.descendant(of: find.byType(BottomSheet), matching: finder);
}

/// The core, as slow as a test wants, or refusing everything.
class _BadChannel implements CoreChannel {
  _BadChannel(this.real, {this.open});

  final CoreChannel real;
  final Future<void>? open;
  bool failing = false;

  @override
  Future<Uint8List> send(Uint8List request) async {
    await open;
    if (!failing) return real.send(request);
    return const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize();
  }

  @override
  Future<void> close() => real.close();
}

void main() {
  setUpAll(loadFonts);

  group('the start', () {
    testWidgets('data that cannot be opened: Try again opens it when it can be', (tester) async {
      late _BadChannel bad;
      final app = await Harness.start(
        tester,
        wrap: (real) => bad = _BadChannel(real)..failing = true,
      );
      expect(find.byKey(const Key('unavailable')), findsOneWidget, reason: screenText());
      await app.tapKey('reload');
      expect(find.byKey(const Key('unavailable')), findsOneWidget, reason: 'it still fails');
      bad.failing = false;
      await app.tapKey('reload');
      expect(find.byKey(const Key('unavailable')), findsNothing);
      await app.startProgram();
    });

    testWidgets('the bar and the name, words only when it takes long', (tester) async {
      final open = Completer<void>();
      final folder = Directory.systemTemp.createTempSync('fittin-app-');
      addTearDown(() => folder.deleteSync(recursive: true));
      final real = openCoreChannel(databasePath: '${folder.path}/fittin.db');
      final state = AppState(
        core: Core(_BadChannel(real, open: open.future)),
        device: TestDevice(),
        deviceLanguage: 'en',
      );
      addTearDown(() => tester.runAsync(real.close));
      addTearDown(state.close);
      await tester.pumpWidget(FittinApp(state: state));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(FittinMark), findsOneWidget);
      expect(find.text('FITTIN'), findsOneWidget);
      double words() => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text(state.s.t('starting')),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(words(), 0, reason: 'a line that flashes says nothing');
      await tester.pump(const Duration(milliseconds: 1300));
      expect(words(), 1);
      // As soon as the core answers the app is there: no drawing is waited for.
      open.complete();
      for (var i = 0; i < 200 && state.phase != Phase.ready; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(FittinTabBar), findsOneWidget, reason: screenText());
      expect(find.byType(StartingScreen), findsNothing);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    });
  });

  group('the hub', () {
    testWidgets('the language changes every word, and the choice is kept', (tester) async {
      final app = await Harness.start(tester);
      await app.openTab('me');
      await app.tap(
        find.descendant(of: find.byKey(const Key('language')), matching: find.text('中文')),
      );
      expect(app.state.language, 'zh');
      expect(app.device.prefs['language'], 'zh');
      expect(find.text('我的 Fittin'), findsOneWidget, reason: screenText());
      expect((await app.ask(app.core.settings)).language, 'zh', reason: 'the core sends Chinese');
    });

    testWidgets('a name is saved, greets on Today, and can be removed', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-name');
      await app.type('name-field', '  Alex ');
      await app.tapKey('name-save');
      expect((await app.ask(app.core.settings)).displayName, 'Alex');
      expect(find.text('Alex'), findsOneWidget);
      await app.openTab('today');
      expect(find.textContaining('Alex'), findsWidgets, reason: screenText());
      await app.openMe('me-name');
      await app.tapText(app.m('removeName'));
      expect((await app.ask(app.core.settings)).displayName, isNull);
      expect(find.text(app.m('addName')), findsOneWidget);
    });

    testWidgets('the logging mode and the signals of a rest are kept in the core', (tester) async {
      final app = await Harness.start(tester);
      expect(app.state.logsInList, isFalse);
      await app.openMe('me-logging');
      await app.tapKey('logging-list');
      expect(app.state.logsInList, isTrue);
      expect((await app.ask(app.core.settings)).logging, const LoggingModeList());

      await app.tapKey('me-rest');
      await app.tapKey('rest-sound');
      final settings = await app.ask(app.core.settings);
      expect((settings.restSound, settings.restVibration), (false, true));
      await app.tap(find.byTooltip(app.t('close')));
      expect(find.text(app.m('vibration')), findsOneWidget, reason: 'the row says what is on');
    });

    testWidgets('kilograms become pounds, also the other way around', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-converter');
      for (final digit in ['1', '0', '0']) {
        await tester.tap(find.descendant(of: find.byType(NumberKeys), matching: find.text(digit)));
        await tester.pump();
      }
      await app.settle();
      String shown() => find
          .descendant(of: find.byKey(const Key('converted')), matching: find.byType(RichText))
          .evaluate()
          .map((element) => (element.widget as RichText).text.toPlainText())
          .join();
      expect(shown(), contains('220.5'));
      expect(
        find.textContaining(weightText(const Weight(value: 220, unit: WeightUnitLbs()))),
        findsOneWidget,
        reason: screenText(),
      );
      await app.tapKey('convert-swap');
      expect(shown(), contains('100'));
    });

    testWidgets('what the alpha kept on the device goes to the core once', (tester) async {
      final app = await Harness.start(
        tester,
        prefs: {'palette': 'inkSaffron', 'glassOpacity': 0.5, 'logMode': 'classic'},
      );
      final settings = await app.ask(app.core.settings);
      expect(settings.palette, 'inkSaffron');
      expect(settings.glass, 0.5);
      expect(settings.logging, const LoggingModeList());
      expect(app.state.design.theme.paletteId, FittinPaletteId.inkSaffron);
    });
  });

  group('gyms', () {
    testWidgets('plates that are taken away change the weights of today', (tester) async {
      final app = await Harness.start(tester);
      await app.startProgram(max: 105);
      await app.openMe('me-gym');
      expect(find.byKey(const Key('gym-sample')), findsOneWidget, reason: screenText());
      // Without the small plates the step is 10 kg.
      for (final size in ['2.5', '1.25']) {
        await app.show(find.byKey(Key('plate-$size-kg')));
        await app.tapKey('plate-$size-kg');
        await app.tap(app.inSheet(find.bySemanticsLabel(app.m('onePairLess'))));
        await app.tapKey('pairs-save');
      }
      final gym = (await app.ask(app.core.gyms)).first;
      expect(gym.saved, isTrue);
      expect(gym.form.plates.map((stock) => stock.plate.value), [25, 20, 15, 10, 5]);
      final loaded = await app.ask(
        () => app.core.load(exercise: 'squat', wanted: kg(101), pick: const PickNearest()),
      );
      expect(loaded.weight, kg(100));
      await app.show(find.byKey(const Key('gym-sample')));
      expect(find.textContaining(app.m('nextStep', {'w': weightText(kg(10))})), findsOneWidget);
    });

    testWidgets('a second gym is added, used, and deleted with a way back', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-gym');
      await app.tapKey('gym-menu');
      await app.tapText(app.m('newGym'));
      await app.type('gym-name', 'Garage');
      await app.tapKey('gym-name-save');
      var gyms = await app.ask(app.core.gyms);
      expect(gyms.first.form.name, 'Garage');
      expect(gyms.first.active, isTrue);

      await app.tapKey('gym-menu');
      await app.tapText(app.m('deleteGym'));
      gyms = await app.ask(app.core.gyms);
      expect(gyms.single.form.name, isNot('Garage'));
      await app.tapText(app.t('undo'));
      gyms = await app.ask(app.core.gyms);
      expect((gyms.first.form.name, gyms.first.active), ('Garage', true));
    });

    testWidgets('a bar of its own for the squat', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-gym');
      await app.show(find.byKey(const Key('bar-add')));
      await app.tapKey('bar-add');
      await app.type('bar-name', 'Squat bar');
      await app.tapKey('bar-weight');
      await app.pad('25');
      await app.tapKey('bar-lifts');
      await app.type('exercise-search', 'squat');
      await app.tapKey('exercise-squat');
      await app.tapKey('pick-done');
      await app.tapKey('bar-save');
      final loaded = await app.ask(
        () => app.core.load(exercise: 'squat', wanted: kg(1), pick: const PickNearest()),
      );
      expect(loaded.weight, kg(25));
      expect(find.text('Squat'), findsOneWidget, reason: 'the bar says what it is for');
    });

    testWidgets('dumbbells in rows, and a row that goes down is refused in words', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-gym');
      await app.show(find.byKey(const Key('gym-kettlebells')));
      await app.tapKey('gym-kettlebells');
      await app.tapKey('row-add');
      await app.tapKey('rowTo');
      await app.pad('1');
      await app.tapKey('rows-save');
      expect(find.text(app.m('gpRows')), findsOneWidget, reason: screenText());
      await app.tapKey('rowTo');
      await app.pad('32');
      await app.tapKey('rows-save');
      final form = (await app.ask(app.core.gyms)).first.form;
      expect(form.kettlebells.single.last, kg(30), reason: 'by 2.5 from 2.5');
    });
  });

  group('the exercise library', () {
    testWidgets('search in both languages and filters', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-exercises');
      expect(find.byType(ExerciseRow), findsWidgets, reason: screenText());
      await app.type('exercise-search', '卧推');
      expect(find.byKey(const Key('exercise-bench_press')), findsOneWidget);
      await app.type('exercise-search', '');
      await app.tapKey('filter-equipment');
      await app.tapKey('kind-EquipmentKindKettlebell');
      final kettlebells = await app.ask(
        () => app.core.exercises('', equipment: const EquipmentKindKettlebell()),
      );
      for (final card in kettlebells.take(2)) {
        expect(find.byKey(Key('exercise-${card.id}')), findsOneWidget);
      }
      expect(find.byKey(const Key('exercise-bench_press')), findsNothing);
      await app.type('exercise-search', 'zzzz');
      expect(find.text(app.state.s.fs('noneCalled', {'name': 'zzzz'})), findsOneWidget);
    });

    testWidgets('an exercise says when it was done and where it is used', (tester) async {
      final app = await Harness.start(tester);
      await app.startProgram();
      await app.finishDay();
      await app.openMe('me-exercises');
      await app.tapKey('exercise-squat');
      expect(find.byKey(const Key('exercise-last')), findsOneWidget, reason: screenText());
      await app.show(find.text(app.m('active')));
      expect(find.text(app.m('active')), findsOneWidget, reason: 'the current plan has it');
      await app.show(find.byKey(const Key('exercise-last')));
      await app.tapKey('exercise-last');
      expect(find.text('Squat Focus'), findsWidgets, reason: screenText());
    });

    testWidgets('one of your own: problems in words, saved, changed, deleted, brought back', (
      tester,
    ) async {
      final app = await Harness.start(tester);
      await app.openMe('me-exercises');
      await app.tapKey('exercise-new');
      await app.tapKey('exercise-save');
      expect(find.byKey(const Key('exercise-problem')), findsOneWidget, reason: screenText());
      await app.type('name-en', 'Pit Squat');
      await app.tapKey('muscle-MuscleQuadriceps');
      await app.tapKey('muscle-MuscleGlutes');
      await app.tapKey('muscle-MuscleGlutes');
      await app.show(find.byKey(const Key('edit-more')));
      await app.tapKey('edit-more');
      final chip = find.widgetWithText(FittinChip, app.state.s.technique(const TechniquePaused()));
      await app.show(chip);
      await app.tap(chip);
      await app.type('edit-tags', 'pit, legs');
      await app.tapKey('exercise-save');
      Future<ExerciseCard?> found() async =>
          (await app.ask(() => app.core.exercises('Pit Squat')))
              .where((card) => card.own)
              .firstOrNull;
      final made = (await found())!;
      final form = (await app.ask(() => app.core.exercise(made.id))).form;
      expect(form.primary, const [MuscleQuadriceps()]);
      expect(form.secondary, const [MuscleGlutes()], reason: 'the second tap');
      expect(form.techniques, const [TechniquePaused()]);
      expect(form.tags, unorderedEquals(['pit', 'legs']));
      // Its page is open.
      await app.tapKey('exercise-edit');
      await app.type('name-en', 'Hip Pit Squat');
      await app.tapKey('exercise-save');
      expect(find.text('Hip Pit Squat'), findsWidgets, reason: screenText());
      await app.show(find.byKey(const Key('exercise-delete')));
      await app.tapKey('exercise-delete');
      expect(await found(), isNull);
      await app.tapText(app.t('undo'));
      expect((await found())!.name, 'Hip Pit Squat');
    });

    testWidgets('a copy starts from its exercise', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-exercises');
      await app.type('exercise-search', 'bench press');
      await app.tapKey('exercise-bench_press');
      await app.tapKey('exercise-copy');
      await app.tapKey('exercise-save');
      final copy = (await app.ask(() => app.core.exercises(''))).singleWhere((card) => card.own);
      final view = await app.ask(() => app.core.exercise(copy.id));
      expect(view.copiedFrom!.id, 'bench_press');
      expect(view.form.primary, isNotEmpty);
    });

    testWidgets('milestone lifts are chosen from the library and given back', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-milestones');
      expect(find.byKey(const Key('milestones-reset')), findsNothing);
      await app.tapKey('milestones-choose');
      await app.type('exercise-search', 'overhead');
      await app.tapKey('exercise-overhead_press');
      await app.tapKey('pick-done');
      var chosen = await app.ask(app.core.milestones);
      expect(chosen.exercises.map((lift) => lift.id), [
        'squat',
        'bench_press',
        'deadlift',
        'overhead_press',
      ]);
      await app.tapKey('milestone-remove-squat');
      chosen = await app.ask(app.core.milestones);
      expect(chosen.exercises.first.id, 'bench_press');
      await app.tapKey('milestones-reset');
      expect((await app.ask(app.core.milestones)).chosen, isFalse);
    });
  });

  for (final language in ['en', 'zh']) {
    testWidgets('the guide explains every kind of set with an example: $language', (tester) async {
      final app = await Harness.start(tester, language: language);
      await app.openMe('me-guide');
      for (final kind in ['straight', 'top', 'backoff', 'amrap', 'warmup']) {
        await app.show(find.text(app.m('g_$kind')));
        expect(find.text(app.m('g_${kind}Body')), findsOneWidget, reason: kind);
        expect(find.text(app.m('g_${kind}Eg')), findsOneWidget, reason: kind);
      }
    });
  }

  group('the look', () {
    testWidgets('a tap on a tile puts its palette on, and it can be copied', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-look');
      await app.show(find.byKey(const Key('palette-midnightCobalt')));
      await app.tapKey('palette-midnightCobalt');
      expect(app.state.design.theme.paletteId, FittinPaletteId.midnightCobalt);
      await app.show(find.byKey(const Key('palette-new')));
      await app.tapKey('palette-new');
      await app.tapKey('palette-save');
      final copy = (await app.ask(app.core.settings)).palettes.single;
      expect(copy.base, 'midnightCobalt', reason: 'a new palette starts from the one in use');
      expect(
        app.state.design.theme.bg,
        FittinPaletteRegistry.themeOf(FittinPaletteId.midnightCobalt).bg,
      );
    });

    testWidgets('a tap on a dot of the hub puts a palette on for good', (tester) async {
      final app = await Harness.start(tester);
      await app.openTab('me');
      await app.tapKey('dot-porcelainInk');
      expect(app.state.design.theme.paletteId, FittinPaletteId.porcelainInk);
      expect((await app.ask(app.core.settings)).palette, 'porcelainInk');
    });

    testWidgets('a copy of each palette of the app passes the checks', (tester) async {
      final app = await Harness.start(tester);
      for (final theme in FittinPaletteRegistry.entries.values) {
        final copy = await app.ask(() => startFrom(app.core, app.state.s, theme, 'x'));
        final checks = await app.ask(() => app.core.checkPalette(copy));
        expect(checks.where((check) => !check.passes), isEmpty, reason: '${theme.paletteId}');
      }
    });

    testWidgets('the glass is kept when the slider is let go', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-look');
      final slider = find.byKey(const Key('glass-opacity'));
      await app.show(slider);
      await Scrollable.ensureVisible(tester.element(slider), alignment: 0.5);
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(slider));
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump();
      final shown = app.state.design.glassOpacity;
      expect(shown, isNot(Glass.defaultOpacity), reason: 'it shows while it moves');
      expect((await app.ask(app.core.settings)).glass, isNull);
      await gesture.up();
      await app.settle();
      expect((await app.ask(app.core.settings)).glass, app.state.design.glassOpacity);
    });

    testWidgets('a palette of your own: what cannot be read is named and fixed', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-look');
      await app.show(find.byKey(const Key('palette-new')));
      await app.tapKey('palette-new');
      await app.tapKey('color-foreground');
      await app.type('color-hex', '#333333');
      await app.tapKey('color-done');
      await app.show(find.byKey(const Key('palette-wrong')));
      expect(find.byKey(const Key('palette-wrong')), findsOneWidget, reason: screenText());
      expect(find.text(app.m('fixFirst')), findsOneWidget);
      while (find.byKey(const Key('fix-0')).evaluate().isNotEmpty) {
        await app.tapKey('fix-0');
      }
      await app.tapKey('palette-save');
      final settings = await app.ask(app.core.settings);
      expect(settings.palette, settings.palettes.single.id);
      expect(app.state.design.theme.customId, settings.palette);

      // It is the one in use, so it can be changed and deleted here.
      await app.show(find.byKey(const Key('palette-delete')));
      await app.tapKey('palette-delete');
      expect((await app.ask(app.core.settings)).palettes, isEmpty);
      expect(app.state.design.theme.paletteId, FittinPaletteId.obsidianBrass);
      expect(app.state.design.theme.customId, isNull);
      await app.tapText(app.t('undo'));
      expect((await app.ask(app.core.settings)).palette, settings.palette);
      expect(app.state.design.theme.customId, settings.palette);
    });
  });

  group('the data', () {
    testWidgets('a backup is made, and restoring it brings the data back', (tester) async {
      final app = await Harness.start(tester);
      final daily = (await app.ask(app.core.backups)).single;
      await app.openTab('me');
      // Pounds after the backup; then the backup is restored.
      await app.tap(find.descendant(of: find.byKey(const Key('unit')), matching: find.text('lb')));
      expect(app.state.unit, const WeightUnitLbs());
      await app.startProgram();
      await app.finishDay();
      await app.openMe('me-backups');
      await app.tapKey('make-backup');
      expect(find.text(app.t('backupMade')), findsOneWidget);
      expect(await app.ask(app.core.backups), hasLength(2));

      await app.tapKey('backup-${daily.name}');
      expect(find.text(app.m('inItNone')), findsOneWidget, reason: 'it says what is in it');
      expect(find.text(app.m('notInIt1', {'n': 1})), findsOneWidget, reason: 'and what is not');
      await app.tapKey('restore');
      expect(app.state.unit, const WeightUnitKg(), reason: 'the data of the backup is back');
      expect(find.byKey(const Key('browse-plans')), findsOneWidget, reason: 'the first screen');
      expect(
        (await app.ask(app.core.backups)).any((backup) => backup.why is BackupWhyBeforeRestore),
        isTrue,
      );
      // And the way back.
      await app.tapText(app.t('undo'));
      expect(app.state.unit, const WeightUnitLbs());
      expect(app.state.home!.recent, hasLength(1));
      expect(find.text(app.m('restoredBack')), findsOneWidget);
    });

    testWidgets('on the web there are no backups, and a file is offered', (tester) async {
      final app = await Harness.start(tester);
      app.device.isWeb = true;
      await app.openMe('me-backups');
      expect(find.text(app.m('webBackupsTitle')), findsOneWidget, reason: screenText());
      expect(find.byKey(const Key('make-backup')), findsNothing);
      await app.tapText(app.m('toExport'));
      expect(find.byKey(const Key('export-json')), findsOneWidget);
    });

    testWidgets('the data goes out as a table and as a whole', (tester) async {
      final app = await Harness.start(tester);
      await app.startProgram();
      await app.finishDay();
      await app.openMe('me-data');
      await app.tapKey('export-csv');
      await app.tapKey('export-json');
      final [csv, json] = app.device.files.values.toList();
      expect(app.device.files.keys.first, endsWith('.csv'));
      expect(csv, startsWith('\u{feff}date,time,'), reason: 'spreadsheets need the mark');
      expect(const LineSplitter().convert(csv), hasLength(greaterThan(5)));
      expect((jsonDecode(json) as Map)['data'], isA<Map<String, Object?>>());
    });

    /// Me > Your data > Import a file, with [file] chosen.
    Future<void> import(Harness app, String? file) async {
      app.device.picked = file;
      if (find.byKey(const Key('import')).evaluate().isEmpty) await app.openMe('me-data');
      await app.tapKey('import');
    }

    /// The file of an app with one workout, whose data is deleted then.
    Future<String> fileOfOne(Harness app) async {
      await app.startProgram();
      await app.finishDay();
      final file = await app.ask(() => app.core.export(const ExportFormatJson()));
      final home = await app.ask(app.core.deleteEverything);
      await app.tester.runAsync(() => app.state.reloadAll(home));
      await app.settle();
      return file.text;
    }

    testWidgets('a file with everything brings it all into an empty app', (tester) async {
      final app = await Harness.start(tester);
      final file = await fileOfOne(app);
      expect(app.state.home!.recent, isEmpty);
      await import(app, null);
      expect(find.byType(BottomSheet), findsNothing, reason: 'no file was chosen');
      await import(app, file);
      expect(find.byKey(const Key('import-add')), findsNothing, reason: 'there is one way only');
      await app.tapKey('import-all');
      expect(find.text(app.m('imported')), findsOneWidget, reason: screenText());
      expect(app.state.home!.recent, hasLength(1));
      expect(app.state.home!.run, isNotNull, reason: 'the program goes on');
    });

    testWidgets('a file is added to what is here, and that can be undone', (tester) async {
      final app = await Harness.start(tester);
      final file = await fileOfOne(app);
      await app.startProgram();
      await app.finishDay();
      final run = app.state.home!.run!;
      await import(app, file);
      expect(find.text(app.m('newOnes', {'n': 1})), findsOneWidget, reason: screenText());
      await app.tapKey('import-add');
      expect(find.text(app.m('added1')), findsOneWidget, reason: screenText());
      expect(app.state.home!.recent, hasLength(2));
      expect(app.state.home!.run!.id, run.id, reason: 'the program here goes on');
      await app.tapText(app.t('undo'));
      expect(app.state.home!.recent, hasLength(1));

      // What is here already is not added twice.
      final own = await app.ask(() => app.core.export(const ExportFormatJson()));
      await import(app, own.text);
      expect(find.text(app.m('nothingNew')), findsOneWidget, reason: screenText());
      expect(find.byKey(const Key('import-add')), findsNothing);
    });

    testWidgets('before a file replaces everything, a browser offers to save it', (tester) async {
      final app = await Harness.start(tester);
      final file = await fileOfOne(app);
      await app.startProgram();
      await app.finishDay();
      await app.finishDay();
      app.device.isWeb = true;
      await import(app, file);
      await app.tapKey('import-replace');
      expect(find.text(app.m('goesN', {'n': 2})), findsOneWidget, reason: screenText());
      await app.tapKey('import-save-first');
      expect(find.text(app.m('savedFirst')), findsOneWidget);
      expect(app.device.files.keys.single, startsWith('fittin-everything-'));
      await app.tapKey('import-replace-yes');
      expect(find.text(app.m('replaced')), findsOneWidget, reason: screenText());
      expect(app.state.home!.recent, hasLength(1));
      // The saved file has what was here.
      await import(app, app.device.files.values.single);
      await app.tapKey('import-add');
      expect(app.state.home!.recent, hasLength(3));
    });

    testWidgets('a file that cannot be read back says why', (tester) async {
      final app = await Harness.start(tester);
      final whole = await app.ask(() => app.core.export(const ExportFormatJson()));
      final table = await app.ask(() => app.core.export(const ExportFormatCsv()));
      final newer = whole.text.replaceFirst('"fittin":1', '"fittin":2');
      for (final (file, reason) in [
        (table.text, 'refusedNotOurs'),
        (newer, 'refusedNewer'),
        (whole.text.substring(0, whole.text.length ~/ 2), 'refusedDamaged'),
      ]) {
        await import(app, file);
        expect(find.text(app.m(reason)), findsOneWidget, reason: screenText());
        await app.tapText(app.m('fine'));
      }
    });

    testWidgets('everything is deleted only after two answers', (tester) async {
      final app = await Harness.start(tester);
      await app.startProgram();
      await app.finishDay();
      await app.openMe('me-data');
      Future<void> first() async {
        await app.show(find.byKey(const Key('delete-all')));
        await app.tapKey('delete-all');
        await app.tapKey('delete-all-yes');
      }

      await first();
      expect(find.text(app.m('deleteReallyQ')), findsOneWidget, reason: screenText());
      await app.tapText(app.m('keepAll'));
      expect((await app.ask(app.core.data)).workouts, 1);
      app.phone.photos.files['photo'] = onePixel;
      await first();
      await tester.tap(find.text(app.m('deleteAll')).last);
      await app.settle();
      expect((await app.ask(app.core.data)).workouts, 0);
      expect(await app.ask(app.core.backups), isEmpty);
      expect(app.phone.photos.files, isEmpty);
      expect(find.byKey(const Key('browse-plans')), findsOneWidget, reason: screenText());
    });
  });

  group('about', () {
    String release(String tag) => jsonEncode({
      'tag_name': tag,
      'html_url': '$releasesPage/tag/$tag',
      'assets': [
        {'name': 'notes.txt', 'browser_download_url': '$releasesPage/notes.txt'},
        {'name': 'fittin.apk', 'browser_download_url': '$releasesPage/fittin.apk'},
      ],
    });

    testWidgets('asks for a newer version only when it is tapped', (tester) async {
      final app = await Harness.start(tester);
      await app.openMe('me-about');
      expect(find.text(appVersion), findsWidgets);
      await app.show(find.byKey(const Key('update-check')));
      await app.tapKey('update-check');
      // No connection: the page itself is offered.
      await app.tapKey('update-page');
      expect(app.device.opened.single, Uri.parse(releasesPage));

      app.device.online = release('v1.7.1');
      await app.tapText(app.t('retry'));
      expect(find.text(app.m('updateNewest')), findsOneWidget, reason: screenText());

      app.device.online = release('v2.1.0');
      await app.tapKey('update-check');
      expect(find.text(app.m('updateFound', {'v': '2.1.0'})), findsOneWidget);
      await app.tapKey('update-get');
      expect(app.device.opened.last, Uri.parse('$releasesPage/fittin.apk'));
      await app.tapKey('update-notes');
      expect(app.device.opened.last, Uri.parse('$releasesPage/tag/v2.1.0'));
    });

    test('a version comes after another', () {
      expect(isNewer('2.0.0', than: '1.7.1'), isTrue);
      expect(isNewer('1.10.0', than: '1.9.2'), isTrue);
      expect(isNewer('2.0.0', than: '2.0.0-dev.1'), isTrue);
      expect(isNewer('2.0.0-dev.2', than: '2.0.0-dev.1'), isTrue);
      expect(isNewer('2.0.0+7', than: '2.0.0'), isFalse);
      expect(isNewer('1.7.1', than: '2.0.0-dev.1'), isFalse);
      expect(isNewer('2.0', than: '2.0.0'), isFalse);
    });

    test('only a page of GitHub is ever opened', () {
      final odd = Release.parse(
        jsonEncode({
          'tag_name': 'v3.0.0',
          'html_url': 'https://example.org/x',
          'assets': [
            {'name': 'a.apk', 'browser_download_url': 'http://github.com/a.apk'},
          ],
        }),
      );
      expect(odd.page, Uri.parse(releasesPage));
      expect(odd.android, isNull);
      expect(() => Release.parse('[]'), throwsFormatException);
      expect(() => Release.parse('{"tag_name": 3}'), throwsFormatException);
    });

    testWidgets('the licences of the fonts are there', (tester) async {
      addFontLicences();
      final app = await Harness.start(tester);
      await app.openMe('me-about');
      await app.show(find.byKey(const Key('about-licences')));
      await app.tapKey('about-licences');
      expect(find.text(app.m('licencesSub')), findsOneWidget, reason: screenText());
      await app.show(find.byKey(const Key('licence-Noto Sans SC')));
      await app.tapKey('licence-Noto Sans SC');
      expect(find.textContaining('SIL OPEN FONT LICENSE'), findsWidgets, reason: screenText());
    });
  });

  testWidgets('a page that could not be read says so in its place, and can try again', (
    tester,
  ) async {
    late final _BadChannel channel;
    final app = await Harness.start(tester, wrap: (real) => channel = _BadChannel(real));
    for (final (page, title) in [
      ('me-gym', 'errGyms'),
      ('me-milestones', 'errMilestones'),
      ('me-backups', 'errBackups'),
      ('me-data', 'errData'),
    ]) {
      await app.openTab('me');
      await app.show(find.byKey(Key(page)));
      channel.failing = true;
      await app.tapKey(page);
      await app.settle(frames: const Duration(milliseconds: 800));
      expect(find.text(app.m(title)), findsOneWidget, reason: '$page: ${screenText()}');
      channel.failing = false;
      await app.tapText(app.t('retry'));
      expect(find.text(app.m(title)), findsNothing, reason: page);
      await app.back();
    }
  });

  testWidgets('data and privacy: where it is, what goes online, and the routes', (tester) async {
    final app = await Harness.start(tester);
    await app.openMe('me-data');
    for (final words in ['pDevice', 'pDeviceBody', 'pNobody', 'pOnline', 'pOnlineBody']) {
      await app.show(find.text(app.m(words)));
      expect(find.text(app.m(words)), findsOneWidget, reason: screenText());
    }
    await app.tapKey('data-routes');
    expect(find.byType(RoutesScreen), findsOneWidget);
  });

  test('both languages have every string of Me and the finder', () {
    expect(meEn.keys.toSet(), meZh.keys.toSet());
    expect(finderEn.keys.toSet(), finderZh.keys.toSet());
  });

  for (final language in ['en', 'zh']) {
    testWidgets('every page of Me fits 320 px at 1.3 times the text: $language', (tester) async {
      final app = await Harness.start(tester, language: language, size: phones['320x640']!);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await app.startProgram();
      await app.finishDay();
      await app.ask(() => app.core.setDisplayName('Maximiliane-Alexandra von Hohenfels'));
      await app.ask(
        () async => app.core.saveExercise(
          'user-exercise:${newId()}',
          (await app.core.exercise('squat')).form.copyWith(nameEn: 'Pit Squat'),
        ),
      );
      final gym = (await app.ask(app.core.gyms)).first;
      await app.ask(
        () => app.core.saveGym(
          'gym:${newId()}',
          gym.form.copyWith(name: 'Kraftraum der Universität Heidelberg, 2. Stock'),
        ),
      );
      await app.settle();

      /// Looks at the whole page, screen by screen: an overflow is an error by itself.
      Future<void> look(String where) async {
        final list = find.byType(Scrollable).last;
        for (var i = 0; i < 12; i++) {
          expectTargets(tester, where);
          final position = tester.state<ScrollableState>(list).position;
          if (position.pixels >= position.maxScrollExtent) break;
          position.jumpTo((position.pixels + 420).clamp(0, position.maxScrollExtent));
          await tester.pump();
        }
      }

      await app.openTab('me');
      await look('the hub');
      for (final page in [
        'me-gym',
        'me-exercises',
        'me-milestones',
        'me-guide',
        'me-look',
        'me-backups',
        'me-data',
        'me-about',
      ]) {
        await app.openMe(page);
        await look(page);
        await app.back();
      }
      for (final sheet in ['me-name', 'me-logging', 'me-rest', 'me-converter']) {
        await app.openMe(sheet);
        expectTargets(tester, sheet);
        await app.tap(find.byTooltip(app.t('close')).last);
      }
      // A file read back in, and the question before it replaces everything.
      app.device.picked = (await app.ask(() => app.core.export(const ExportFormatJson()))).text;
      app.device.isWeb = true;
      await app.openMe('me-data');
      await app.tapKey('import');
      expectTargets(tester, 'what is in the file');
      await app.tapKey('import-replace');
      expectTargets(tester, 'replacing everything');
      await app.tap(find.byTooltip(app.t('close')).last);
      await app.back();
      app.device.isWeb = false;
      // Old workouts from a table: before, with every question, and what would be added.
      await app.openMe('me-data');
      await app.show(find.byKey(const Key('import-tables')));
      await app.tapKey('import-tables');
      await app.settle(frames: const Duration(milliseconds: 800));
      await look('no table yet');
      await app.tapKey('table-paste');
      expectTargets(tester, 'pasting cells');
      await app.tap(find.byTooltip(app.t('close')).last);
      app.phone.files.choose(
        'a very long name of an old training log 2019-2023.csv',
        'Date,Blah,Weight,Reps\n03/04/2023,Squat,140,five\n05/04/2023,Zercher Hold,80,8\n',
      );
      await app.show(find.byKey(const Key('table-file')));
      await app.tapKey('table-file');
      await look('the questions of a table');
      await app.back();
      await app.show(find.byKey(const Key('import-tables')));
      await app.tapKey('import-tables');
      await app.settle(frames: const Duration(milliseconds: 800));
      app.phone.files.choose(
        'old.csv',
        'Date,Exercise,kg,Reps\n2023-04-03,Squat,140,5\n2023-04-05,Zercher Hold,80,8\n',
      );
      await app.tapKey('table-file');
      await look('what a table would add');
      await app.back();
      await app.back();
      // The pages behind the pages.
      await app.openMe('me-exercises');
      await app.type('exercise-search', 'squat');
      await app.tapKey('exercise-squat');
      await look('an exercise');
      await app.show(find.byKey(const Key('exercise-copy')));
      await app.tapKey('exercise-copy');
      await app.show(find.byKey(const Key('edit-more')));
      await app.tapKey('edit-more');
      await look('the exercise editor');
      await app.back();
      await app.back();
      await app.back();
      await app.openMe('me-look');
      await app.show(find.byKey(const Key('palette-new')));
      await app.tapKey('palette-new');
      await look('the palette editor');
      await app.tapKey('color-accent');
      expectTargets(tester, 'the colour sheet');
      await app.tapKey('color-done');
      await app.back();
      await app.back();
      await app.openMe('me-gym');
      for (final sheet in ['bar-add', 'gym-collars', 'gym-dumbbells', 'plate-20-kg']) {
        await app.show(find.byKey(Key(sheet)));
        await app.tapKey(sheet);
        expectTargets(tester, sheet);
        await app.tap(find.byTooltip(app.t('close')).last);
      }
    });
  }

  test('the time of a backup says today, or the day', () {
    final now = DateTime.now();
    final early = DateTime(now.year, now.month, now.day, 6, 12);
    expect(
      recentText(const Strings('en'), early.millisecondsSinceEpoch.toDouble()),
      'Today, 06:12',
    );
    final before = early.subtract(const Duration(days: 3)).millisecondsSinceEpoch.toDouble();
    expect(
      recentText(const Strings('zh'), before),
      '${dateText(const Strings('zh'), before)} 06:12',
    );
  });
}
