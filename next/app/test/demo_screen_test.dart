import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/bridge_demo/demo_screen.dart';
import 'package:fittin/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_channel.dart';

String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  test('weights print without needless zeros', () {
    expect(formatWeight(const Weight(value: 102.5, unit: WeightUnitKg())), '102.5 kg');
    expect(formatWeight(const Weight(value: 225, unit: WeightUnitLbs())), '225 lb');
    expect(formatWeight(const Weight(value: 1.25, unit: WeightUnitKg())), '1.25 kg');
    expect(formatWeight(const Weight(value: 100, unit: WeightUnitKg())), '100 kg');
    expect(formatWeight(const Weight(value: 0, unit: WeightUnitKg())), '0 kg');
    expect(formatWeight(const Weight(value: 101.647, unit: WeightUnitKg())), '101.647 kg');
  });

  testWidgets('shows what the core says and follows the chosen unit', (tester) async {
    final channel = FakeChannel();
    await tester.pumpWidget(FittinApp(core: Core(channel)));
    expect(find.text('Starting the core…'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(textOf(tester, 'about'), 'Core fake, database schema 2');
    expect(textOf(tester, 'plan-count'), '2 plans in the database');
    expect(find.text('• TSA 9 周'), findsOneWidget);
    expect(textOf(tester, 'total'), 'Load 102.5 kg');
    expect(textOf(tester, 'plates'), 'Each side: 1 × 41.25 kg');

    await tester.tap(find.text('lb'));
    await tester.pumpAndSettle();
    expect(channel.unit, const WeightUnitLbs());
    expect(textOf(tester, 'total'), 'Load 100 lb');
    expect(textOf(tester, 'plates'), 'Each side: 1 × 27.5 lb');

    await tester.enterText(find.byKey(const Key('wanted')), '30');
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), 'Load 45 lb');
    expect(textOf(tester, 'plates'), 'Empty bar');

    await tester.enterText(find.byKey(const Key('wanted')), 'abc');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('total')), findsNothing);
  });

  testWidgets('says so when the core cannot be reached', (tester) async {
    final channel = FakeChannel()..unavailable = 'open in another tab';
    await tester.pumpWidget(FittinApp(core: Core(channel)));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'error'), 'The core is not available: open in another tab');
    expect(find.byKey(const Key('about')), findsNothing);
    expect(find.text('Starting the core…'), findsNothing);
  });

  testWidgets('shows a refusal and recovers on the next good input', (tester) async {
    await tester.pumpWidget(FittinApp(core: Core(FakeChannel())));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('wanted')), '-5');
    await tester.pumpAndSettle();
    expect(textOf(tester, 'error'), startsWith('The core refused:'));
    await tester.enterText(find.byKey(const Key('wanted')), '60');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('error')), findsNothing);
    expect(textOf(tester, 'total'), 'Load 60 kg');
  });
}
