// The rendered bar, plates and dumbbells: every part has its picture, what a screen reader hears,
// and that every load stays inside the drawing.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:fittin/design/components/equipment_images.dart';
import 'package:fittin/design/components/equipment_painter.dart';
import 'package:fittin/design/components/equipment_parts.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin_api/fittin_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Plates _plates(double bar, List<(double, int)> plates, {bool lb = false, bool bothSides = true}) {
  final unit = lb ? const WeightUnitLbs() : const WeightUnitKg();
  return Plates(
    bar: Weight(value: bar, unit: unit),
    collarEach: Weight(value: 0, unit: unit),
    bothSides: bothSides,
    perSide: [
      for (final (weight, count) in plates)
        PlateCount(
          plate: Weight(value: weight, unit: unit),
          count: count,
        ),
    ],
    overSleeve: false,
  );
}

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  String language = 'en',
  Size size = const Size(390, 844),
  double textScale = 1,
  DesignController? controller,
  bool reducedMotion = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    DesignHost(
      controller: controller ?? DesignController(TestDevice()),
      language: language,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reducedMotion,
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Align(alignment: Alignment.topCenter, child: child),
          ),
        ),
      ),
    ),
  );
}

/// The colours on a drawing of this size, as (x, y, red, green, blue, alpha).
Future<List<(int, int, int, int, int, int)>> _pixels(
  WidgetTester tester,
  CustomPainter painter,
  Size size,
) async {
  final recorder = ui.PictureRecorder();
  // Room around it, to see what is drawn outside.
  const edge = 20;
  painter.paint(Canvas(recorder)..translate(edge.toDouble(), edge.toDouble()), size);
  final width = size.width.round() + 2 * edge;
  return (await tester.runAsync(() async {
    final image = await recorder.endRecording().toImage(width, size.height.round() + 2 * edge);
    final bytes = (await image.toByteData())!.buffer.asUint8List();
    return [
      for (var i = 0; i < bytes.length; i += 4)
        if (bytes[i + 3] > 12)
          (
            (i ~/ 4) % width - edge,
            (i ~/ 4) ~/ width - edge,
            bytes[i],
            bytes[i + 1],
            bytes[i + 2],
            bytes[i + 3],
          ),
    ];
  }))!;
}

List<DrawnPlate> _flat(List<(double, int)> plates, {String unit = 'kg'}) => [
  for (final (weight, count) in plates)
    for (var i = 0; i < count; i++) DrawnPlate(weight, unit),
];

StagePainter _stage(List<DrawnPlate> plates, {List<DrawnPlate>? before, double progress = 1}) =>
    StagePainter(
      images: EquipmentImages.instance,
      load: SleeveLoad(plates, before: before, progress: progress),
      floorShadow: const Color(0x00000000),
    );

void main() {
  // First, before a widget asks for the pictures: a test with a fake clock never reads them.
  testWidgets('every part has its picture, and all of them are under 2 MB', (tester) async {
    final names = {
      for (final name in EquipmentParts.stage.keys) 'stage_$name',
      for (final name in EquipmentParts.front.keys) 'front_$name',
      for (var i = 0; i < EquipmentParts.bells.length; i++) 'bell_$i',
    };
    final files = Directory('assets/equipment').listSync().whereType<File>().toList();
    expect(
      files.map((file) => file.uri.pathSegments.last.replaceAll('.webp', '')).toSet(),
      names,
      reason: 'run tool/models/pack.py',
    );
    expect(files.fold(0, (sum, file) => sum + file.lengthSync()), lessThan(2 * 1000 * 1000));

    await tester.runAsync(EquipmentImages.instance.warm);
    for (final name in names) {
      final image = EquipmentImages.instance[name];
      expect(image, isNotNull, reason: name);
      final [view, ...rest] = name.split('_');
      final part = switch (view) {
        'stage' => EquipmentParts.stage[rest.join('_')]!,
        'front' => EquipmentParts.front[rest.join('_')]!,
        _ => EquipmentParts.bells[int.parse(rest.single)].part,
      };
      expect((image!.width, image.height), (part.w, part.h), reason: name);
    }
  });

  group('plates', () {
    test('competition sizes have their own picture, others a blank one with their number', () {
      expect(DrawnPlate(25, 'kg').part, 'kg25');
      expect(DrawnPlate(1.25, 'kg').part, 'kg1_25');
      expect(DrawnPlate(45, 'lb').part, 'lb45');
      final odd = DrawnPlate(12.5, 'kg');
      expect(odd.blank, isTrue);
      expect(odd.diameter, DrawnPlate(10, 'kg').diameter);
      // Lighter than everything there is.
      expect(DrawnPlate(0.1, 'kg').diameter, DrawnPlate(0.25, 'kg').diameter);
    });

    test('weights are written without empty decimals', () {
      expect([20.0, 2.5, 1.25, 0.5].map(DrawnPlate.number), ['20', '2.5', '1.25', '0.5']);
    });
  });

  group('the drawing', () {
    const loads = <String, List<(double, int)>>{
      'empty': [],
      'one plate': [(20, 1)],
      'one of each': [(25, 1), (20, 1), (15, 1), (10, 1), (5, 1), (2.5, 1), (1.25, 1)],
      'more than a sleeve holds': [(25, 14), (20, 2), (2.5, 1)],
      'thick ones': [(50, 6)],
      'an odd one': [(12.5, 2)],
    };
    for (final MapEntry(key: name, value: load) in loads.entries) {
      testWidgets('$name: nothing is cut off', (tester) async {
        for (final size in const [Size(326, 170), Size(256, 170), Size(256, 96), Size(700, 170)]) {
          final drawn = await _pixels(tester, _stage(_flat(load)), size);
          expect(drawn, isNotEmpty);
          for (final (x, y, _, _, _, _) in drawn) {
            expect(x, inInclusiveRange(0, size.width), reason: '$size');
            expect(y, inInclusiveRange(-1, size.height), reason: '$size');
          }
        }
        const list = Size(256, 64);
        final front = FrontPainter(
          images: EquipmentImages.instance,
          load: SleeveLoad(_flat(load)),
          bothSides: true,
        );
        for (final (x, y, _, _, _, _) in await _pixels(tester, front, list)) {
          expect(x, inInclusiveRange(-1, list.width));
          expect(y, inInclusiveRange(-1, list.height));
        }
      });
    }

    bool red((int, int, int, int, int, int) p) => p.$3 > 90 && p.$3 > 2 * p.$4 && p.$3 > 2 * p.$5;

    testWidgets('plates on one side only are drawn on the right only', (tester) async {
      const size = Size(300, 64);
      Future<(int, int)> reds({required bool bothSides}) async {
        final drawn = await _pixels(
          tester,
          FrontPainter(
            images: EquipmentImages.instance,
            load: SleeveLoad(_flat(const [(25, 2)])),
            bothSides: bothSides,
          ),
          size,
        );
        return (
          drawn.where((p) => red(p) && p.$1 < 150).length,
          drawn.where((p) => red(p) && p.$1 >= 150).length,
        );
      }

      final (left, right) = await reds(bothSides: true);
      expect(left, greaterThan(50));
      expect(right, greaterThan(50));
      final (none, one) = await reds(bothSides: false);
      expect(none, 0);
      expect(one, right);
    });

    testWidgets('a change ends in the new load, by way of both', (tester) async {
      const size = Size(326, 170);
      final before = _flat(const [(25, 1)]), after = _flat(const [(20, 1)]);
      int blues(List<(int, int, int, int, int, int)> drawn) =>
          drawn.where((p) => p.$5 > 90 && p.$5 > 2 * p.$3).length;
      final start = await _pixels(tester, _stage(after, before: before, progress: 0), size);
      expect(start.where(red).length, greaterThan(1000));
      expect(blues(start), 0);
      final end = await _pixels(tester, _stage(after, before: before), size);
      expect(end.where(red), isEmpty);
      final still = await _pixels(tester, _stage(after), size);
      expect(end.length, still.length);
      for (final (i, pixel) in still.indexed) {
        expect((end[i].$1, end[i].$2), (pixel.$1, pixel.$2));
        expect(end[i].$3, closeTo(pixel.$3, 3));
      }
    });
  });

  group('widgets', () {
    testWidgets('say the load in words', (tester) async {
      Future<void> says(Widget child, String label, {String language = 'en'}) async {
        await _show(tester, child, language: language);
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
        expect(tester.takeException(), isNull);
      }

      const load = [(25.0, 2), (10.0, 1), (1.25, 1)];
      for (final (compact, stage) in const [(false, false), (true, false), (false, true)]) {
        await says(
          PlateBar(plates: _plates(20, load), compact: compact, stage: stage),
          'Per side 25 × 2 · 10 · 1.25 kg, bar 20 kg',
        );
        expect(find.text('Per side 25 × 2 · 10 · 1.25'), findsOneWidget);
      }
      await says(PlateBar(plates: _plates(20, const [])), 'Empty bar · 20 kg');
      await says(
        PlateBar(plates: _plates(0, const [(25, 1)], bothSides: false)),
        'On the bar 25 kg, bar 0 kg',
      );
      await says(
        PlateBar(plates: _plates(45, const [(45, 1)], lb: true)),
        '每侧 45 lb, 杠 45 lb',
        language: 'zh',
      );
      await says(const DumbbellGlyph(weight: '22.5', unit: 'kg'), '22.5 kg, per dumbbell');
      await says(
        const DumbbellGlyph(weight: '50', unit: 'lb', perHand: false),
        '50 lb, 合计负重',
        language: 'zh',
      );
    });

    testWidgets('have their three heights, and no caption when none is wanted', (tester) async {
      Future<double> height(Widget child) async {
        await _show(tester, child);
        return tester.getSize(find.byWidget(child)).height;
      }

      final plates = _plates(20, const [(20, 1)]);
      expect(await height(PlateBar(plates: plates, caption: false)), 96);
      expect(await height(PlateBar(plates: plates, caption: false, compact: true)), 64);
      expect(await height(PlateBar(plates: plates, caption: false, stage: true)), 170);
      expect(await height(PlateBar(plates: plates, caption: false, height: 120)), 120);
      for (final (large, stage, high) in const [
        (false, false, 64.0),
        (true, false, 90.0),
        (false, true, 150.0),
      ]) {
        final glyph = DumbbellGlyph(
          weight: '30',
          unit: 'kg',
          caption: false,
          large: large,
          stage: stage,
        );
        expect(await height(glyph), high);
      }
    });

    testWidgets('fit a small phone with big letters', (tester) async {
      await tester.runAsync(loadFonts);
      for (final language in const ['en', 'zh']) {
        await _show(
          tester,
          Column(
            children: [
              PlateBar(
                plates: _plates(20, const [(25, 14), (20, 2), (15, 1), (10, 1), (5, 1), (2.5, 1)]),
                stage: true,
              ),
              const DumbbellGlyph(weight: '102.5', unit: 'lb', stage: true),
            ],
          ),
          language: language,
          size: const Size(320, 640),
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('dumbbells grow with the weight', (tester) async {
      Future<int> size(String weight, String unit) async {
        await _show(tester, DumbbellGlyph(weight: weight, unit: unit));
        final paint = tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((it) => it.painter)
            .whereType<DumbbellPainter>()
            .single;
        return paint.size;
      }

      expect(await size('0.5', 'kg'), 0);
      expect(await size('200', 'kg'), EquipmentParts.bells.length - 1);
      final sizes = [
        for (final w in const ['2', '10', '22.5', '40', '60']) await size(w, 'kg'),
      ];
      expect(sizes, [...sizes]..sort());
      expect(sizes.toSet().length, sizes.length);
      // The same weight in pounds is the same dumbbell.
      expect(await size('88.5', 'lb'), await size('40', 'kg'));
    });

    testWidgets('a new load slides on, at once with reduced motion', (tester) async {
      SleeveLoad load() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((it) => it.painter)
          .whereType<StagePainter>()
          .single
          .load;
      final controller = DesignController(TestDevice());
      Future<void> show(List<(double, int)> plates, {bool reducedMotion = false}) => _show(
        tester,
        PlateBar(plates: _plates(20, plates)),
        controller: controller,
        reducedMotion: reducedMotion,
      );
      await show(const [(20, 1)]);
      expect(load().progress, 1);
      await show(const [(20, 1), (5, 1)]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(load().progress, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(load().progress, 1);
      expect(load().plates, _flat(const [(20, 1), (5, 1)]));
      // The same load again does not move.
      await show(const [(20, 1), (5, 1)]);
      await tester.pump(const Duration(milliseconds: 16));
      expect(load().progress, 1);
      await show(const [(25, 1)], reducedMotion: true);
      await tester.pump();
      expect(load().progress, 1);
    });
  });
}
