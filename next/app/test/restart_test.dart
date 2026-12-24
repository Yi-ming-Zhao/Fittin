// The steps of integration_test/bridge_test.dart, here on this machine: a set recorded
// without a max is asked for its weight, and it is there after the core starts again.
@TestOn('vm')
library;

import 'package:fittin/app/app.dart';
import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/channel.dart';
import 'package:fittin/bridge/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('a set recorded without a max is there after the core starts again', (tester) async {
    final app = await Harness.start(tester);
    await app.openPrograms();
    await app.choosePlan('GZCLP 4-Day 12-Week');
    expect(find.text('Your maxes'), findsOneWidget);
    await app.tapText('Start the program');
    await app.tap(find.byKey(const Key('start-day')));
    await app.tap(find.byKey(const Key('done')));
    expect(find.text('Enter the weight first.'), findsOneWidget, reason: 'no weight is made up');
    await app.pad('60');
    expect(find.byKey(const Key('rest')), findsOneWidget);

    // The same database, a new core and a new app, as after the app was closed.
    final open = (await tester.runAsync(app.core.home))!.open.single;
    await tester.runAsync(app.core.close);
    final core = Core(openCoreChannel(databasePath: '${app.folder.path}/fittin.db'));
    final state = AppState(core: core, device: app.device, deviceLanguage: 'en');
    addTearDown(() => tester.runAsync(core.close));
    addTearDown(state.close);
    await tester.pumpWidget(FittinApp(key: UniqueKey(), state: state));
    for (var i = 0; i < 100 && find.byKey(const Key('continue-workout')).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('continue-workout')), findsOneWidget);
    final again = (await tester.runAsync(() => core.workout(open.id)))!;
    expect(again.entries.first.sets.first.done?.weight, kg(60));
  });
}
