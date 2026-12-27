// The chart of bodyweight: round numbers on its axis, and a finger that reads off a day.
import 'package:fittin/design/design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  test('the value axis has three to five round numbers around all values', () {
    List<double> ticks(List<double> values) => ValueScale.of(values).ticks;
    expect(ticks([80.4, 82.9]), [80, 81, 82, 83]);
    expect(ticks([71, 98]), [70, 80, 90, 100]);
    expect(ticks([17.2, 18.9]), [17, 18, 19]);
    // One value, or nearly one, stands in the middle and not on an edge.
    final one = ValueScale.of([82.5]);
    expect((one.low, one.high), (82, 83));
    for (var low = 40.0; low < 160; low += 7.3) {
      for (final range in [0.0, 0.3, 1.7, 4.0, 9.9, 38.0]) {
        final scale = ValueScale.of([low, low + range]);
        expect(scale.low, lessThanOrEqualTo(low));
        expect(scale.high, greaterThanOrEqualTo(low + range));
        expect(scale.ticks.length, inInclusiveRange(2, 5), reason: '$low $range ${scale.ticks}');
      }
    }
  });

  testWidgets('a finger reads off the nearest day, also at the edges', (tester) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Center(
            child: TrendChart(
              points: [
                for (var i = 0; i < 5; i++)
                  TrendPoint(at: i * 86400000.0, value: 80.0 + i, average: 80.0 + i / 2),
              ],
              axisText: (value) => '$value',
              dateText: (at) => 'day ${at ~/ 86400000}',
              readout: (point) => ('${point.value} kg', 'average ${point.average}'),
              semanticsLabel: 'Bodyweight',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Bodyweight'), findsOneWidget);
    expect(find.textContaining('average'), findsNothing);
    final box = tester.getRect(find.byType(TrendChart));
    final finger = await tester.startGesture(box.centerRight - const Offset(8, 0));
    await tester.pump(kPressTimeout);
    expect(find.text('84.0 kg'), findsOneWidget);
    // The readout stays on the chart.
    expect(tester.getRect(find.text('average 82.0')).right, lessThan(320));
    await finger.moveTo(box.center - const Offset(20, 0));
    await finger.moveTo(box.centerLeft + const Offset(30, 0));
    await tester.pump();
    expect(find.text('80.0 kg'), findsOneWidget);
    expect(tester.getRect(find.text('average 80.0')).left, greaterThanOrEqualTo(0));
    await finger.up();
  });
}
