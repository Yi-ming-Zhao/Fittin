// Runs on a real device or emulator: the app, the bridge, the Rust core built for that
// device, and a database file in the app's own folder.
import 'dart:io';

import 'package:fittin/app/app.dart';
import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/channel.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/main.dart';
import 'package:fittin/platform/platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Answers come from another thread, so wait for real time, not only for frames.
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  final giveUp = DateTime.now().add(const Duration(seconds: 30));
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(giveUp)) fail('never appeared: $finder');
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tapWhenThere(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder.last);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder.last);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a program starts, a set is recorded, and both are there after a restart', (
    tester,
  ) async {
    final folder = await appFolder();
    for (final suffix in ['', '-wal', '-shm']) {
      final file = File('$folder/fittin.db$suffix');
      if (file.existsSync()) file.deleteSync();
    }
    final device = await openDevice(folder);
    device.prefs.clear();

    var core = Core(openCoreChannel(databasePath: '$folder/fittin.db'));
    var state = AppState(core: core, device: device, deviceLanguage: 'en');
    await tester.pumpWidget(FittinApp(state: state));
    await tapWhenThere(tester, find.byKey(const Key('browse-plans')));
    await tapWhenThere(tester, find.byKey(const Key('plan-gzclp-4day-12week')));
    await tapWhenThere(tester, find.byKey(const Key('plan-start')));
    for (var i = 0; i < 4; i++) {
      await tapWhenThere(tester, find.byKey(const Key('max-next')));
    }
    await tapWhenThere(tester, find.byKey(const Key('review-start')));
    await waitFor(tester, find.byKey(const Key('start-day')));
    await tapWhenThere(tester, find.byKey(const Key('start-day')));
    await waitFor(tester, find.byKey(const Key('set-panel')));
    // The first set asks for a weight: no max was entered, so none is made up.
    await tapWhenThere(tester, find.byKey(const Key('enter-weight')));
    Finder pad(String text) =>
        find.descendant(of: find.byType(BottomSheet), matching: find.text(text));
    for (final key in ['6', '0', 'Set']) {
      await tapWhenThere(tester, pad(key));
    }
    await tapWhenThere(tester, find.byKey(const Key('done')));
    await waitFor(tester, find.byKey(const Key('rest')));
    state.close();
    await core.close();
    expect(File('$folder/fittin.db').existsSync(), isTrue, reason: 'the database is a file');

    // The core again from nothing, as after the app was closed.
    core = Core(openCoreChannel(databasePath: '$folder/fittin.db'));
    state = AppState(core: core, device: device, deviceLanguage: 'en');
    await tester.pumpWidget(FittinApp(key: UniqueKey(), state: state));
    await waitFor(tester, find.byKey(const Key('continue-workout')));
    await tapWhenThere(tester, find.byKey(const Key('continue-workout')));
    await waitFor(tester, find.byKey(const Key('set-panel')));
    final open = (await core.home()).open.single;
    final sets = (await core.workout(open.id)).entries.expand((entry) => entry.sets);
    expect(sets.map((set) => set.done?.weight?.value).whereType<double>(), [60]);
    state.close();
    await core.close();
  });
}
