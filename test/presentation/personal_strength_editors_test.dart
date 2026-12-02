import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/presentation/widgets/plan_table_import.dart';
import 'package:fittin_v2/src/presentation/widgets/drop_segment_editor.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';

void main() {
  testWidgets('edit two rows, preview changed reps, undo the batch at 390px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: PlanTableImport(zh: false)),
    );
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tester.enterText(
      find.byType(TextField),
      'Squat\t3\t5\t60\nBench\t4\t5\t45',
    );
    await tap(find.text('Preview paste'));
    await tap(find.text('Edit in grid'));
    await tap(find.text('Edit cell range'));
    Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );
    await tester.enterText(field('Range (e.g. B2:D5)'), 'C1:C2');
    await tester.enterText(field('New value'), '8');
    await tester.pump();
    await tap(find.text('Apply to 2 cells'));
    await tap(find.text('Validate and preview grid'));
    expect(find.textContaining('3 × 8 · 60'), findsOneWidget);
    await tap(find.byTooltip('Undo'));
    await tap(find.text('Validate and preview grid'));
    expect(find.textContaining('3 × 5 · 60'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'drop editor only uses the prescription when explicitly selected',
    (tester) async {
      List<DropSegment>? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: TextButton(
                child: const Text('Open'),
                onPressed: () async {
                  result = await editDropSegments(
                    ctx,
                    zh: false,
                    prescription: false,
                    segments: [],
                    targets: [DropSegment('middle', 22.5, 8)],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.text('Use prescribed continuations'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '6');
      await tester.pump();
      await tester.tap(find.text('Save to set'));
      await tester.pumpAndSettle();
      expect(result, [DropSegment('middle', 22.5, 6)]);
    },
  );
}
