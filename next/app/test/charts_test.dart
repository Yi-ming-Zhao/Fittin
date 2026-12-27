// The charts: round numbers on the axis, a line that shows nothing that was not there, and a
// point that is chosen by a finger or by a screen reader.
import 'package:fittin/design/design.dart';
import 'package:fittin/platform/platform.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart' show TestDevice, loadFonts;

final _days = [
  for (final day in const [1, 8, 15, 29]) DateTime(2026, 11, day),
];
const _values = [100.0, 105.0, 102.5, 110.0];

Future<void> _show(WidgetTester tester, Widget chart) async {
  final Device device = TestDevice();
  await tester.pumpWidget(
    DesignHost(
      controller: DesignController(device),
      language: 'en',
      child: MaterialApp(
        home: Scaffold(body: SizedBox(width: 360, child: chart)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  test('the axis has round numbers around the values', () {
    final line = NiceScale.around(const [151, 163.5]);
    expect(line.ticks, [150.0, 155.0, 160.0, 165.0]);
    expect((line.share(150), line.share(165)), (0, 1));
    // Bars stand on zero, however alike they are.
    expect(NiceScale.around(const [40, 44], fromZero: true).ticks, [0.0, 20.0, 40.0, 60.0]);
    expect(NiceScale.around(const [0, 0], fromZero: true).max, greaterThan(0));
    // Half a kilogram does not fill the chart.
    final still = NiceScale.around(const [100, 100.5]);
    expect(still.share(100.5) - still.share(100), lessThan(0.3));
    expect((tickText(2.5), tickText(160)), ('2.5', '160'));
  });

  test('the line stays between its points', () {
    final path = smoothPath(const [
      Offset(0, 50),
      Offset(10, 50),
      Offset(20, 10),
      Offset(30, 12),
      Offset(40, 12),
    ]);
    final bounds = path.computeMetrics().single;
    for (var at = 0.0; at < bounds.length; at += 0.5) {
      final y = bounds.getTangentForOffset(at)!.position.dy;
      expect(y, inInclusiveRange(9.99, 50.01));
    }
  });

  testWidgets('a tap chooses the nearest point, and its card opens what it is from', (
    tester,
  ) async {
    int? opened;
    await _show(
      tester,
      LineChart(
        dates: _days,
        lines: const [ChartLine(values: _values)],
        dateText: (day) => '${day.day}',
        semanticsLabel: 'Squat',
        note: (i) => ChartNote(value: '${_values[i]}', unit: 'kg', lines: ['day ${_days[i].day}']),
        onOpen: (i) => opened = i,
      ),
    );
    final chart = tester.getRect(find.byType(LineChart));
    expect(find.byKey(const Key('chart-note')), findsNothing);
    await tester.tapAt(chart.bottomRight - const Offset(20, 60));
    await tester.pump();
    expect(find.text('day 29'), findsOneWidget);
    // A drag goes along the line.
    await tester.dragFrom(chart.bottomRight - const Offset(20, 60), const Offset(-160, 0));
    await tester.pump();
    expect(find.text('day 15'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chart-note')));
    expect(opened, 2);
  });

  testWidgets('a screen reader goes through the points', (tester) async {
    final semantics = tester.ensureSemantics();
    await _show(
      tester,
      LineChart(
        dates: _days,
        lines: const [ChartLine(values: _values)],
        dateText: (day) => '${day.day}',
        semanticsLabel: 'Squat',
        note: (i) => ChartNote(value: '${_values[i]}', unit: 'kg', lines: const []),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Squat'));
    tester.semantics.performAction(find.semantics.byLabel('Squat'), SemanticsAction.decrease);
    await tester.pump();
    expect(node.getSemanticsData().value, '110.0 kg');
    tester.semantics.performAction(find.semantics.byLabel('Squat'), SemanticsAction.decrease);
    await tester.pump();
    expect(node.getSemanticsData().value, '102.5 kg');
    semantics.dispose();
  });

  testWidgets('a bar is chosen by its whole column', (tester) async {
    int? chosen;
    await _show(
      tester,
      BarChart(
        chosen: 3,
        onChosen: (bar) => chosen = bar,
        bars: [
          for (final (i, value) in const [40.0, 0.0, 44.0, 12.0].indexed)
            ChartBar(value: value, label: 'W${i + 1}', semanticsLabel: 'Week ${i + 1}'),
        ],
      ),
    );
    final chart = tester.getRect(find.byType(BarChart));
    // The second week is empty; its column can still be chosen.
    await tester.tapAt(Offset(chart.left + 30 + (chart.width - 30) * 0.37, chart.top + 20));
    expect(chosen, 1);
  });
}
