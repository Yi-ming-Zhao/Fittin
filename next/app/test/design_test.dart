// The design system: the theme scope keeps its choices, and every component (the gallery,
// section by section) fits a 320 px phone in English and Chinese at text scale 1.0 and 1.3,
// with touch targets of at least 48 px (56 for the stepper and Done).
import 'dart:io';

import 'package:fittin/app/preview.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/design/gallery.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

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

CustomThemePalette _custom(String id) => CustomThemePalette(
  id: id,
  name: 'Chalk',
  brightness: Brightness.dark,
  colors: const {
    'background': '#0B0A09',
    'surface': '#161412',
    'foreground': '#F5EFE6',
    'mutedForeground': '#A39A8C',
    'accent': '#E0B062',
    'accentInk': '#1A1206',
    'strength': '#D98B5F',
    'cardio': '#9D82D1',
    'success': '#8DBF6A',
    'warning': '#E2A84B',
    'danger': '#E07065',
  },
);

void main() {
  group('theme scope', () {
    test('starts on Obsidian Brass with glass at 72 %', () {
      final controller = DesignController(TestDevice());
      expect(controller.paletteKey, 'obsidianBrass');
      expect(controller.theme.paletteId, FittinPaletteId.obsidianBrass);
      expect(controller.glassOpacity, Glass.defaultOpacity);
      expect(Glass.defaultOpacity, 0.72);
    });

    test('keeps the palette and the glass opacity in the prefs', () {
      final device = TestDevice();
      final controller = DesignController(device);
      var changes = 0;
      controller.addListener(() => changes++);
      controller.setPalette(FittinPaletteId.porcelainInk);
      controller.setGlassOpacity(0.5);
      expect(changes, 2);
      expect(device.prefs[DesignController.prefPalette], 'porcelainInk');
      expect(device.prefs[DesignController.prefGlass], 0.5);

      final again = DesignController(device);
      expect(again.theme.paletteId, FittinPaletteId.porcelainInk);
      expect(again.theme.brightness, Brightness.light);
      expect(again.glassOpacity, 0.5);
    });

    test('keeps the glass opacity in its range', () {
      final device = TestDevice();
      final controller = DesignController(device)..setGlassOpacity(0.01);
      expect(controller.glassOpacity, Glass.minOpacity);
      controller.setGlassOpacity(3);
      expect(controller.glassOpacity, Glass.maxOpacity);
      device.prefs[DesignController.prefGlass] = -1;
      expect(DesignController(device).glassOpacity, Glass.minOpacity);
    });

    test('keeps custom palettes, and falls back when the chosen one is gone', () {
      final device = TestDevice();
      final controller = DesignController(device)..setCustomPalette(_custom('user-palette:chalk'));
      expect(controller.paletteKey, 'user-palette:chalk');
      expect(controller.theme.customId, 'user-palette:chalk');
      expect(controller.theme.bg, const Color(0xFF0B0A09));

      final again = DesignController(device);
      expect(again.customPalettes.single.name, 'Chalk');
      expect(again.theme.customId, 'user-palette:chalk');

      again.removeCustomPalette('user-palette:chalk');
      expect(again.customPalettes, isEmpty);
      expect(again.theme.paletteId, FittinPaletteId.obsidianBrass);
      expect(DesignController(device).paletteKey, 'obsidianBrass');
    });

    test('an unknown or broken stored palette shows the default', () {
      final device = TestDevice()
        ..prefs[DesignController.prefPalette] = 'retired'
        ..prefs[DesignController.prefCustoms] = 'not json';
      final controller = DesignController(device);
      expect(controller.theme.paletteId, FittinPaletteId.obsidianBrass);
      expect(controller.customPalettes, isEmpty);
    });

    test("the alpha's light theme becomes Porcelain Ink", () {
      final device = TestDevice()..prefs['theme'] = 'light';
      expect(DesignController(device).theme.paletteId, FittinPaletteId.porcelainInk);
      device.prefs['theme'] = 'dark';
      expect(DesignController(device).theme.paletteId, FittinPaletteId.obsidianBrass);
    });

    test("a preview's palette is shown but never saved", () {
      final device = TestDevice()..prefs[DesignController.prefPalette] = 'midnightCobalt';
      final controller = DesignController(device, forcedPalette: 'porcelainInk');
      expect(controller.theme.paletteId, FittinPaletteId.porcelainInk);
      expect(device.prefs[DesignController.prefPalette], 'midnightCobalt');
    });
  });

  group('every component at 320 px', () {
    setUpAll(loadFonts);

    for (final language in ['en', 'zh']) {
      for (final scale in [1.0, 1.3]) {
        for (final section in gallerySections) {
          testWidgets('$section, $language, text ×$scale', (tester) async {
            tester.view.devicePixelRatio = 1;
            // Tall, so the whole section is built at once.
            tester.view.physicalSize = const Size(320, 9000);
            addTearDown(tester.view.reset);
            final semantics = tester.ensureSemantics();
            await tester.pumpWidget(
              GalleryApp(
                device: TestDevice(),
                preview: Preview(
                  screen: 'gallery',
                  section: section,
                  language: language,
                  textScale: scale,
                ),
                deviceLanguage: 'en',
              ),
            );
            for (var i = 0; i < 6; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            expect(tester.takeException(), isNull);
            expect(find.bySemanticsLabel('gallery-end'), findsOneWidget);

            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            if (section == 'logging') {
              for (final button in find.byType(StepButton).evaluate()) {
                final size = button.size!;
                expect(size.width, greaterThanOrEqualTo(Targets.gym));
                expect(size.height, greaterThanOrEqualTo(Targets.gym));
              }
            }
            if (section == 'actions') {
              final done = find.widgetWithText(PrimaryButton, language == 'zh' ? '完成' : 'Done');
              expect(tester.getSize(done).height, greaterThanOrEqualTo(Targets.gym));
            }
            semantics.dispose();
          });
        }
      }
    }
  });
}
