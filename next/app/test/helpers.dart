// Runs the app in widget tests on the real Rust core (built by hook/build.dart for this
// machine), with a database in a new folder for each test.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fittin/app/account.dart';
import 'package:fittin/app/app.dart';
import 'package:fittin/app/demo.dart';
import 'package:fittin/app/format.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/app/preview.dart';
import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/channel.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/history/history_strings.dart';
import 'package:fittin/features/session/card_stack.dart';
import 'package:fittin/features/session/session_screen.dart';
import 'package:fittin/features/today/today_strings.dart';
import 'package:fittin/platform/platform.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:material_ui/material_ui.dart';

import 'fake_phone.dart';

/// The bundled fonts, so text is measured as on a phone (the test font is wider).
Future<void> loadFonts() async {
  const families = {
    'Inter': 'Inter-Variable.ttf',
    'Fraunces': 'Fraunces-Variable.ttf',
    'JetBrains Mono': 'JetBrainsMono-Variable.ttf',
    'Instrument Sans': 'InstrumentSans-Variable.ttf',
    'Instrument Serif': 'InstrumentSerif-Regular.ttf',
    'NotoSansSC': 'NotoSansSC-AppSubset.ttf',
  };
  for (final MapEntry(key: family, value: file) in families.entries) {
    final path = File('assets/fonts/$file');
    if (!path.existsSync()) continue;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(path.readAsBytesSync())));
    await loader.load();
  }
}

/// Prefs in memory, and a record of beeps.
class TestDevice implements Device {
  @override
  final Map<String, Object?> prefs = {};
  int beeps = 0;
  bool awake = false;

  @override
  void savePrefs() {}

  @override
  void unlockSound() {}

  @override
  void beep() => beeps++;

  int vibrations = 0;

  @override
  void vibrate() => vibrations++;

  @override
  void keepAwake(bool on) => awake = on;

  @override
  bool canShowRest = true;
  bool allowsRest = true;
  int restAsked = 0;

  @override
  Future<bool> allowRest() async {
    restAsked++;
    return allowsRest;
  }

  /// What stands on the lock screen.
  RestNotice? notice;

  @override
  void showRest(RestNotice? notice) => this.notice = notice;

  /// The files the app gave the lifter, and the pages it opened.
  final files = <String, String>{};
  final pictures = <String, Uint8List>{};
  final opened = <Uri>[];

  /// What the internet answers; null when there is none.
  String? online;

  @override
  Future<bool> shareFile(String name, Uint8List bytes, {required String type}) async {
    if (type == 'image/png') {
      pictures[name] = bytes;
    } else {
      // The decoder drops the mark at the start, which spreadsheets need.
      final marked = bytes.length > 2 && bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf;
      files[name] = '${marked ? '\u{feff}' : ''}${utf8.decode(bytes)}';
    }
    return true;
  }

  /// The file the lifter chooses.
  String? picked;

  @override
  Future<String?> pickTextFile() async => picked;

  @override
  Future<void> openUrl(Uri url) async => opened.add(url);

  @override
  Future<String> fetch(Uri url) async => online ?? (throw StateError('no connection'));

  @override
  String system = 'android';

  @override
  bool isWeb = false;

  int reloads = 0;

  @override
  void reload() => reloads++;
}

/// The phone sizes every screen is tested at.
const phones = {'320x640': Size(320, 640), '390x844': Size(390, 844)};

class Harness {
  Harness._(this.tester, this.folder, this.core, this.state, this.device, this.phone);

  final WidgetTester tester;
  final Directory folder;
  final Core core;
  final AppState state;
  final TestDevice device;
  final FakePhone phone;

  /// The app on a fresh database, with the device in [language], at [size].
  static Future<Harness> start(
    WidgetTester tester, {
    String language = 'en',
    Size size = const Size(390, 844),
    CoreChannel? channel,
    CoreChannel Function(CoreChannel real)? wrap,
    Map<String, Object?> prefs = const {},
    Demo demo = Demo.empty,
    String? palette,
    AccountLink? link,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final folder = Directory.systemTemp.createTempSync('fittin-app-');
    if (demo != Demo.empty) {
      // For pictures only (test/shots): the core of the tests has no made-up lifter.
      File(Platform.environment['FITTIN_DEMO_DB']!).copySync('${folder.path}/fittin.db');
    }
    final real = channel ?? openCoreChannel(databasePath: '${folder.path}/fittin.db');
    final core = Core(wrap == null ? real : wrap(real));
    final device = TestDevice()..prefs.addAll(prefs);
    final phone = FakePhone();
    final state = AppState(
      core: core,
      device: device,
      deviceLanguage: language,
      phone: phone,
      forcedLanguage: demo == Demo.empty ? null : language,
      forcedPalette: palette,
      prepare: demo == Demo.empty ? null : () => dressDemo(demo, core),
      link: link,
    );
    final harness = Harness._(tester, folder, core, state, device, phone)..setClock();
    addTearDown(harness._close);
    await tester.pumpWidget(FittinApp(state: state));
    await harness.settle();
    return harness;
  }

  /// The app's clock goes on with the frames that are pumped, from the real time now, which
  /// is that of the core. Again after a long pump: the core has not lived through it.
  void setClock() {
    final began = DateTime.now().millisecondsSinceEpoch, first = tester.binding.clock.now();
    state.nowMs = () =>
        began + tester.binding.clock.now().difference(first).inMilliseconds.toDouble();
  }

  Future<void> _close() async {
    state.close();
    await tester.runAsync(() async {
      await core.close();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    folder.deleteSync(recursive: true);
  }

  /// Lets the core answer everything asked, and the screens draw what it said.
  Future<void> settle({Duration frames = const Duration(milliseconds: 400)}) async {
    var quiet = 0;
    for (var i = 0; i < 2000 && quiet < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
      await tester.pump(const Duration(milliseconds: 16));
      quiet = core.pending == 0 ? quiet + 1 : 0;
    }
    expect(core.pending, 0, reason: 'the core never answered');
    // Routes and sheets move in.
    for (var t = Duration.zero; t < frames; t += const Duration(milliseconds: 100)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder finder) async {
    await show(finder);
    // Into the middle of the list, not its bottom edge, where the tab bar floats over it.
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pump();
    await tester.tap(finder);
    await settle();
  }

  /// From Today without a plan: the plan library, on its own tab.
  Future<void> openPrograms() => tap(find.byKey(const Key('browse-plans')));

  /// Plans tab → the plan [id] → the same [max] for every lift → review → Today.
  /// An empty [max] leaves every lift unknown.
  Future<void> startFromPlans(String id, {required String max}) async {
    await openTab('plans');
    await tap(find.byKey(Key('plan-$id')));
    await tester.tap(find.byKey(const Key('plan-start')));
    await settle();
    final lifts = (await tester.runAsync(() => core.program(id)))!.maxes.length;
    for (var i = 0; i < lifts; i++) {
      for (final digit in max.split('')) {
        await tester.tap(find.descendant(of: find.byType(NumberKeys), matching: find.text(digit)));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('max-next')));
      await settle();
    }
    await tester.tap(find.byKey(const Key('review-start')));
    await settle(frames: const Duration(milliseconds: 1000));
  }

  /// From Today: a workout without a plan and without exercises.
  Future<void> startEmpty() async {
    await tap(find.byKey(const Key('free-training')));
    // The page opens with the choice of exercises.
    state.navigator.currentState!.pop();
    await settle();
    await tap(find.byKey(const Key('free-blank')));
  }

  Future<void> openHistory() => tapText(t('history'));

  /// From Today: History → More → the workouts put away. Without a finished workout there
  /// is no way to History, and Today links to them itself.
  Future<void> openPutAway() async {
    final link = find.text(HistoryStrings(state.s).putAway);
    await show(find.text(TodayStrings(state.s).recent));
    if (link.evaluate().isNotEmpty) return tap(link);
    await openHistory();
    await tap(find.byKey(const Key('history-menu')));
    await tap(find.byKey(const Key('put-away')));
  }

  /// Switches the shell to the tab [id] (today, plans, ai, pr, body, me).
  Future<void> openTab(String id) => tap(find.byKey(Key('tab-$id')));

  Future<void> tapText(String text) async {
    await show(find.text(text));
    await tap(find.text(text).last);
  }

  /// Scrolls the screen's list until [finder] is built, when it is not yet.
  Future<void> show(Finder finder) async {
    if (finder.evaluate().isNotEmpty) return;
    final lists = find.byType(Scrollable);
    for (final list in [for (var i = 0; i < lists.evaluate().length; i++) lists.at(i)]) {
      for (final delta in [200.0, -200.0]) {
        try {
          await tester.scrollUntilVisible(finder, delta, scrollable: list, maxScrolls: 60);
          // Let the list come to rest, so it does not move on after it is found.
          for (var i = 0; i < 12; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          return;
        } on Object {
          // Not this way in this list.
        }
      }
    }
  }

  /// Types [digits] on the number pad and confirms with its button [done].
  Future<void> pad(String digits, {String? done}) async {
    for (final key in digits.split('')) {
      await tester.tap(
        find.descendant(of: find.byType(BottomSheet), matching: find.text(key)).last,
      );
      await tester.pump();
    }
    await tap(
      find
          .descendant(of: find.byType(BottomSheet), matching: find.text(done ?? state.s.t('set')))
          .last,
    );
  }

  /// A tile or a line of the sheet behind the ⋯ of the session's dock.
  Future<void> more(String tile) async {
    await tap(find.byKey(const Key('dock-more')));
    await tap(find.byKey(Key('tile-$tile')));
  }

  /// Taps or, with [drag], slides to [rpe] on the ruler; below 6 it opens the picker.
  Future<void> rate(double rpe, {bool drag = false}) async {
    final ruler = tester.getRect(find.byKey(const Key('rpe-ruler')));
    final to = ruler.centerLeft + Offset(RpeRuler.centerOf(rpe, ruler.width), 0);
    if (drag) {
      final gesture = await tester.startGesture(
        to.dx > ruler.center.dx
            ? ruler.centerLeft + const Offset(80, 0)
            : ruler.centerRight - const Offset(40, 0),
      );
      final way =
          to -
          (to.dx > ruler.center.dx
              ? ruler.centerLeft + const Offset(80, 0)
              : ruler.centerRight - const Offset(40, 0));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(way / 10);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
    } else {
      await tester.tapAt(to);
    }
    await settle();
  }

  /// Finish, and yes to the question what will count as not done.
  Future<void> finish() async {
    await tap(find.byKey(const Key('finish')));
    await tap(find.byKey(const Key('finish-yes')));
  }

  /// Swipes the set card [by] pixels that way, far enough to count unless said otherwise.
  Future<void> swipe(SwipeDirection direction, {double by = 160}) async {
    final offset = switch (direction) {
      SwipeDirection.up => Offset(0, -by),
      SwipeDirection.down => Offset(0, by),
      SwipeDirection.left => Offset(-by, 0),
      SwipeDirection.right => Offset(by, 0),
    };
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const Key('set-card'))));
    for (var i = 0; i < 16; i++) {
      await gesture.moveBy(offset / 16);
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Held still, so the speed does not count.
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await settle();
  }

  /// Types into the exercise picker and waits for the answer.
  Future<void> searchExercise(String text) async {
    // On a small screen it is scrolled away with the list.
    await show(find.byKey(const Key('exercise-search')));
    await tester.enterText(find.byKey(const Key('exercise-search')), text);
    // It asks once the typing stops for a moment.
    await tester.pump(const Duration(milliseconds: 150));
    await settle();
  }

  SessionState get session => tester.state(find.byType(SessionScreen));

  /// The menu of an exercise of the session, from the list of its exercises.
  Future<void> exerciseMenu(String name) async {
    // A message ("Note saved") lies over the title for three seconds.
    if (find.byType(Toast).evaluate().isNotEmpty) await tester.pump(const Duration(seconds: 4));
    await settle();
    await tap(find.byKey(const Key('exercise-title')));
    await tap(find.byTooltip(t('exOptions', {'name': name})).first);
  }

  String t(String key, [Map<String, Object?> values = const {}]) => state.s.t(key, values);

  /// Starts GZCLP with every max at [max] kg, through the core, and shows Today.
  Future<Home> startProgram({double max = 100, String id = 'gzclp'}) async {
    final home = await tester.runAsync(() async {
      final programs = await core.programs();
      final gzclp = programs.firstWhere((program) => program.id.contains(id));
      final setup = await core.setup(gzclp.id);
      return core.startRun(
        id: newId(),
        program: gzclp.id,
        maxes: [
          for (final lift in setup.maxes)
            LiftMax(
              lift: lift.lift,
              max: Weight(value: max, unit: const WeightUnitKg()),
            ),
        ],
      );
    });
    state.showHome(home!);
    await settle();
    return home;
  }

  /// The next day of the program, every set done as aimed, finished: through the core.
  Future<WorkoutView> finishDay() async {
    final view = await tester.runAsync(() async {
      final run = (await core.home()).run!;
      final workout = await core.startWorkout(id: newId(), day: run.nextDay ?? 0);
      final changes = <Change>[
        for (final entry in workout.entries)
          for (final set in entry.sets)
            ChangeRecord(
              set: set.id,
              done: DoneSet(
                weight: set.aimWeight ?? (needsWeightless(entry) ? null : kg(20)),
                reps: set.aimReps ?? minReps(set.planned?.reps) ?? 5,
              ),
            ),
        const ChangeFinish(),
      ];
      return core.command(workout: workout.id, id: newId(), changes: changes);
    });
    await tester.runAsync(state.refreshHome);
    await settle();
    return view!;
  }
}

Weight kg(double value) => Weight(value: value, unit: const WeightUnitKg());

/// Every button on screen is at least 48 px each way; the days of a month are as wide as a
/// seventh of the phone allows.
void expectTargets(WidgetTester tester, String where) {
  for (final element in find.byType(Pressable).hitTestable().evaluate()) {
    final pressable = element.widget as Pressable;
    if (!pressable.enabled) continue;
    final size = element.size!;
    final page = element.findAncestorWidgetOfExactType<PageScaffold>()?.key;
    final least = page == const Key('calendar-page') ? 36.0 : 47.9;
    expect(
      size.width >= least && size.height >= 47.9,
      isTrue,
      reason: '$where: ${pressable.semanticLabel ?? pressable.child} is $size',
    );
  }
}

/// Every label on screen is whole and nothing is under 11 px. Names in the way back may be
/// cut, and so may what a card says in two or more lines of what is behind it.
void expectWhole(WidgetTester tester, String where, {Finder? except}) {
  final cut = {...?except?.evaluate().map((element) => element.renderObject)};
  for (final element in find.byType(RichText).hitTestable().evaluate()) {
    final text = element.renderObject! as RenderParagraph;
    if (cut.contains(text)) continue;
    final words = text.text.toPlainText();
    expect(
      text.didExceedMaxLines && text.maxLines == 1,
      isFalse,
      reason: '$where: "$words" is cut',
    );
    final size = text.text.style?.fontSize;
    if (size == null || words.trim().isEmpty) continue;
    final shown = text.textScaler.scale(size) * text.getTransformTo(null).getMaxScaleOnAxis();
    expect(shown, greaterThanOrEqualTo(10.9), reason: '$where: "$words" has $shown px');
  }
}

/// An exercise that never had a weight: done without one.
bool needsWeightless(EntryView entry) =>
    entry.sets.every((set) => set.aimWeight == null && set.planned?.target is! TargetLoad);

/// Every text on screen, for messages when a test fails.
String screenText() => find
    .byType(Text)
    .evaluate()
    .map(
      (element) =>
          (element.widget as Text).data ?? (element.widget as Text).textSpan?.toPlainText(),
    )
    .whereType<String>()
    .join(' | ');
