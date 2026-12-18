// Runs on a real device or emulator: the app, the bridge, the Rust core built for that
// device, and a database file in the app's own folder.
import 'dart:io';

import 'package:fittin/bridge/channel.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/main.dart';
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app shows what the core says and keeps the chosen unit', (tester) async {
    final path = await databasePath();
    for (final suffix in ['', '-wal', '-shm']) {
      final file = File('$path$suffix');
      if (file.existsSync()) file.deleteSync();
    }

    var core = Core(openCoreChannel(databasePath: path));
    await tester.pumpWidget(FittinApp(core: core));
    await waitFor(tester, find.text('Load 102.5 kg'));
    expect(find.textContaining(RegExp(r'^Core \d+\.\d+\.\d+, database schema 2$')), findsOneWidget);
    expect(find.text('5 plans in the database'), findsOneWidget);
    expect(find.text('Each side: 1 × 25 kg + 1 × 15 kg + 1 × 1.25 kg'), findsOneWidget);

    await tester.tap(find.text('lb'));
    await waitFor(tester, find.text('Load 100 lb'));
    expect(find.text('Each side: 1 × 25 lb + 1 × 2.5 lb'), findsOneWidget);
    await core.close();
    expect(File(path).existsSync(), isTrue, reason: 'the database is a file in the app folder');

    // The core again from nothing, as after the app was closed.
    core = Core(openCoreChannel(databasePath: path));
    await tester.pumpWidget(FittinApp(key: UniqueKey(), core: core));
    await waitFor(tester, find.text('Load 100 lb'));
    await core.close();
  });
}
