import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/domain/equipment_geometry.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:fittin_v2/src/presentation/widgets/strength_hardware.dart';

void main() {
  test(
    'calibrated geometry, mirrored loading, counted collars and finite sleeve space',
    () {
      final clip = computePlateBreakdown(
            totalWeight: 120,
            unit: 'kg',
            barWeight: 20,
          ),
          weighted = computePlateBreakdown(
            totalWeight: 120,
            unit: 'kg',
            barWeight: 20,
            collarEach: 2.5,
          );
      final a = BarAssembly(clip), b = BarAssembly(weighted);
      expect(clip.mountedWeight, 120);
      expect(weighted.mountedWeight, 120);
      expect(a.weighted, false);
      expect(b.weighted, true);
      expect(
        a.discs
            .where((d) => d.side == 1)
            .fold<double>(0, (n, d) => n + d.weight),
        50,
      );
      expect(
        b.discs
            .where((d) => d.side == 1)
            .fold<double>(0, (n, d) => n + d.weight),
        47.5,
      );
      expect(b.collarStart, b.discs.last.outer);
      expect(discShape(25, 'kg').width, 27);
      expect(discShape(20, 'kg').diameter, 450);
      for (var i = 0; i < b.discs.length; i += 2) {
        expect(b.discs[i].outer, -b.discs[i + 1].outer);
      }
      expect(
        BarAssembly(
          computePlateBreakdown(totalWeight: 2000, unit: 'kg', barWeight: 20),
        ).overflow,
        true,
      );
    },
  );
  testWidgets('equipment material and geometry reference sheet', (
    tester,
  ) async {
    final family = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'));
    await family.load();
    tester.view.physicalSize = const Size(720, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final load = computePlateBreakdown(
          totalWeight: 170,
          unit: 'kg',
          barWeight: 20,
          collarEach: 2.5,
        ),
        a = BarAssembly(load);
    final clips = BarAssembly(
      computePlateBreakdown(totalWeight: 170, unit: 'kg', barWeight: 20),
    );
    Widget view(String text, HardwarePainter p, double h) => Expanded(
      child: Column(
        children: [
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'Inter',
              color: Color(0xffd7cbb7),
              fontSize: 15,
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: h,
            child: CustomPaint(painter: p),
          ),
        ],
      ),
    );
    HardwarePainter draw(
      BarAssembly? assembly,
      bool close, {
      double yaw = .78,
      double? kg,
      String label = '',
    }) => HardwarePainter(
      assembly: assembly,
      dumbbellKg: kg,
      label: label,
      yaw: yaw,
      close: close,
      macro: close,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xff191918),
          body: RepaintBoundary(
            key: const ValueKey('sheet'),
            child: ColoredBox(
              color: const Color(0xff191918),
              child: Column(
                children: [
                  view(
                    '170 kg   /   20 kg bar + counted collars',
                    draw(a, false),
                    180,
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        view('2.5 kg collar', draw(a, true), 164),
                        view('Uncounted spring clip', draw(clips, true), 164),
                      ],
                    ),
                  ),
                  view(
                    'Fixed dumbbell   /   24 kg each',
                    draw(null, false, kg: 24, label: '24 kg'),
                    178,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byKey(const ValueKey('sheet')),
      // Skia on Linux rasterizes the type differently from CoreText. Both
      // reviewed references require exact pixel equality, including the plates.
      matchesGoldenFile(
        Platform.isLinux
            ? 'goldens/personal-strength-hardware-linux.png'
            : 'goldens/personal-strength-hardware.png',
      ),
    );
  });
}
