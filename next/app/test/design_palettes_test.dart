// The palette guard tests of Fittin 1.6 (test/presentation/theme_palette_test.dart at
// v1.6.0), on the 2.0 design system: eight complete palettes, contrast, no cyan or teal,
// Material roles in step with Fittin roles, fixed equipment colours, bundled fonts.
import 'dart:io';
import 'dart:typed_data';

import 'package:fittin/design/palettes.dart';
import 'package:fittin/design/tokens.dart';
import 'package:fittin/design/typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Fittin palette registry', () {
    test('contains eight complete palettes with stable identifiers', () {
      expect(FittinPaletteRegistry.ids, FittinPaletteId.values);
      expect(FittinPaletteRegistry.entries, hasLength(8));

      for (final entry in FittinPaletteRegistry.entries.entries) {
        final theme = entry.value;
        expect(theme.paletteId, entry.key);
        expect(theme.chartSeries, hasLength(6));
        expect(theme.themeableColors, hasLength(greaterThanOrEqualTo(50)));
        expect(theme.themeableColors.values, everyElement(isA<Color>()));
      }
    });

    test('stable storage keys decode and unknown values safely fall back', () {
      expect(FittinPaletteId.values.map((id) => id.storageKey), [
        'obsidianBrass',
        'midnightCobalt',
        'bordeauxVelvet',
        'porcelainInk',
        'espressoEmber',
        'graphiteOrchid',
        'inkSaffron',
        'oliveManuscript',
      ]);
      for (final id in FittinPaletteId.values) {
        expect(FittinPaletteRegistry.decode(id.storageKey), id);
      }
      expect(FittinPaletteRegistry.decode('retired-theme'), FittinPaletteId.obsidianBrass);
      expect(FittinPaletteRegistry.decode(null), FittinPaletteId.obsidianBrass);
    });
  });

  group('Palette guardrails', () {
    for (final entry in FittinPaletteRegistry.entries.entries) {
      final id = entry.key;
      final theme = entry.value;

      test('${id.storageKey} meets contrast requirements', () {
        expect(_contrast(theme.fg, theme.bg), greaterThanOrEqualTo(4.5));
        expect(_contrast(theme.fg, theme.surfaceHi), greaterThanOrEqualTo(4.5));
        expect(_contrast(theme.accentInk, theme.accent), greaterThanOrEqualTo(4.5));
        expect(_contrast(theme.fgDim, theme.surfaceSolid), greaterThanOrEqualTo(3));
        expect(_contrast(theme.borderHi, theme.surfaceSolid), greaterThanOrEqualTo(3));
        expect(_contrast(theme.chartAxis, theme.bg), greaterThanOrEqualTo(3));
        expect(_contrast(theme.accent, theme.bg), greaterThanOrEqualTo(3));
        if (id == FittinPaletteId.porcelainInk) {
          expect(_contrast(theme.fgMuted, theme.bg), greaterThanOrEqualTo(4.5));
        }
      });

      test('${id.storageKey} contains no cyan or teal theme colors', () {
        for (final colorEntry in theme.themeableColors.entries) {
          expect(
            _isCyanOrTeal(colorEntry.value),
            false,
            reason: '${id.storageKey}.${colorEntry.key} is cyan/teal',
          );
        }
        for (final colorEntry in _materialColorRoles(theme.colorScheme).entries) {
          expect(
            _isCyanOrTeal(colorEntry.value),
            false,
            reason: '${id.storageKey}.material.${colorEntry.key} is cyan/teal',
          );
        }
      });

      test('${id.storageKey} keeps Material and Fittin roles synchronized', () {
        final scheme = theme.colorScheme;
        expect(scheme.brightness, theme.brightness);
        expect(scheme.primary, theme.accent);
        expect(scheme.onPrimary, theme.accentInk);
        expect(scheme.primaryContainer, theme.accentDim);
        expect(scheme.primaryFixed, theme.accent);
        expect(scheme.primaryFixedDim, theme.accentPressed);
        expect(scheme.secondaryFixed, theme.chartSeries[1]);
        expect(scheme.tertiaryFixed, theme.info);
        expect(scheme.surface, theme.surfaceSolid);
        expect(scheme.surfaceDim, theme.bgDeep);
        expect(scheme.surfaceBright, theme.surfaceHi);
        expect(scheme.onSurface, theme.fg);
        expect(scheme.onSurfaceVariant, theme.fgDim);
        expect(scheme.outline, theme.borderHi);
        expect(scheme.outlineVariant, theme.border);
        expect(scheme.error, theme.danger);
        expect(scheme.errorContainer, theme.dangerSubtle);
        expect(scheme.shadow, theme.shadowStrong);
        expect(scheme.scrim, theme.scrim);
      });
    }
  });

  group('The two colours of a rest', () {
    void check(FittinTheme theme, String name) {
      final pairs = {
        'within and over': (theme.restWithin, theme.restOver),
        'within and the accent': (theme.restWithin, theme.accent),
        'over and the accent': (theme.restOver, theme.accent),
      };
      for (final MapEntry(key: pair, value: (a, b)) in pairs.entries) {
        final light = theme.brightness == Brightness.light;
        final least = light && pair == 'over and the accent' ? overFromAccent : 0.095;
        expect(looksApart(a, b, least: least), isTrue, reason: '$name: $pair');
      }
      for (final color in [theme.restWithin, theme.restOver]) {
        // Small numbers are written in them.
        for (final ground in [theme.surfaceSolid, theme.bg]) {
          expect(_contrast(color, ground), greaterThanOrEqualTo(4.5), reason: name);
        }
      }
    }

    test('differ from each other and from the accent in every palette', () {
      for (final theme in FittinPaletteRegistry.entries.values) {
        check(theme, theme.key);
      }
    });

    test('and in one a lifter made with a green accent and one colour for two things', () {
      CustomThemePalette made(String id, Brightness brightness, Map<String, String> colors) =>
          CustomThemePalette(
            id: 'user-palette:$id',
            name: id,
            brightness: brightness,
            colors: {
              'cardio': '#294873',
              'strength': '#B94A48',
              'danger': '#A33335',
              'success': '#376B37',
              'warning': '#80510C',
              ...colors,
            },
          );
      check(
        themeFromCustomPalette(
          made('light', Brightness.light, {
            'background': '#F3EEE5',
            'surface': '#FBF8F2',
            'foreground': '#211D19',
            'mutedForeground': '#746A61',
            'accent': '#376B37',
            'accentInk': '#FFFFFF',
          }),
        ),
        'green on paper',
      );
      check(
        themeFromCustomPalette(
          made('dark', Brightness.dark, {
            'background': '#090806',
            'surface': '#171512',
            'foreground': '#F7F1E5',
            'mutedForeground': '#9A9082',
            'accent': '#E0B45E',
            'accentInk': '#181108',
            'success': '#91C979',
            'warning': '#E0B45E',
            'danger': '#E07B72',
            'cardio': '#7396CE',
          }),
        ),
        'amber on black',
      );
      check(
        themeFromCustomPalette(
          made('dark green', Brightness.dark, {
            'background': '#090806',
            'surface': '#171512',
            'foreground': '#F7F1E5',
            'mutedForeground': '#9A9082',
            'accent': '#8CC47A',
            'accentInk': '#181108',
            'success': '#91C979',
            'warning': '#E0B45E',
            'danger': '#E07B72',
            'cardio': '#7396CE',
          }),
        ),
        'green on black',
      );
    });
  });

  test('fixed domain palettes remain explicit and theme-independent', () {
    expect(OlympicEquipmentPalette.plate25, const Color(0xFFB94A48));
    expect(OlympicEquipmentPalette.plate20, const Color(0xFF416F9F));
    expect(OlympicEquipmentPalette.plate15, const Color(0xFFC3A74A));
    expect(OlympicEquipmentPalette.plate10, const Color(0xFF4E7A45));
    expect(ExportPalette.canvas, const Color(0xFFFFFFFF));
    expect(ExportPalette.ink, const Color(0xFF111111));
    expect(ExportPalette.qrForeground, const Color(0xFF000000));
    expect(ExportPalette.qrBackground, const Color(0xFFFFFFFF));
  });

  test('all curated theme fonts are bundled for offline startup', () {
    const assets = {
      'Inter': 'assets/fonts/Inter-Variable.ttf',
      'JetBrains Mono': 'assets/fonts/JetBrainsMono-Variable.ttf',
      'Instrument Sans': 'assets/fonts/InstrumentSans-Variable.ttf',
      'Instrument Serif': 'assets/fonts/InstrumentSerif-Regular.ttf',
      'Fraunces': 'assets/fonts/Fraunces-Variable.ttf',
      'NotoSansSC': 'assets/fonts/NotoSansSC-AppSubset.ttf',
    };
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('google_fonts:')));
    for (final asset in assets.entries) {
      final file = File(asset.value);
      expect(file.existsSync(), isTrue, reason: '${asset.key} is missing');
      expect(file.lengthSync(), greaterThan(40000));
      expect(pubspec, contains('family: ${asset.key}'));
      expect(pubspec, contains('asset: ${asset.value}'));
    }
    for (final theme in FittinPaletteRegistry.entries.values) {
      for (final language in ['en', 'zh']) {
        final type = FittinType.of(theme, language: language);
        expect(type.display.fontFamily, theme.displayFontFamily);
        expect(type.body.fontFamily, theme.uiFontFamily);
        expect(type.numHero.fontFamily, theme.numFontFamily);
        // Chinese text falls back to the bundled subset, not to a platform font first.
        expect(type.body.fontFamilyFallback, contains(cjkFontFamily));
        expect(type.numHero.fontFamilyFallback, contains(cjkFontFamily));
      }
    }
  });

  test('the web page starts on the palette background, without a flash', () {
    final index = File('web/index.html').readAsStringSync();
    expect(index, contains('viewport-fit=cover'));
    expect(index, contains("localStorage.getItem('fittin.prefs')"));
    for (final theme in FittinPaletteRegistry.entries.values) {
      String hex(Color color) =>
          "'#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}'";
      final key = theme.paletteId.storageKey;
      expect(index, contains('$key: ${hex(theme.bg)}'));
      expect(index, contains('$key: [${hex(theme.fg)}, ${hex(theme.fgDim)}]'), reason: 'the bar');
    }
  });

  test('every Chinese character the app writes is in the bundled subset', () {
    // tool/subset_cjk_font.py makes the subset from the sources; run it after adding text.
    final subset = _cmap(File('assets/fonts/NotoSansSC-AppSubset.ttf').readAsBytesSync());
    final missing = <String>{};
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final rune in file.readAsStringSync().runes) {
        if (rune >= 0x3400 && rune <= 0x9FFF && !subset.contains(rune)) {
          missing.add(String.fromCharCode(rune));
        }
      }
    }
    expect(missing, isEmpty, reason: 'run tool/subset_cjk_font.py');
  });
}

/// The code points of a TrueType font's format 4 or 12 cmap.
Set<int> _cmap(List<int> bytes) {
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  int u16(int at) => data.getUint16(at);
  int u32(int at) => data.getUint32(at);
  final tables = u16(4);
  var cmap = 0;
  for (var i = 0; i < tables; i++) {
    final record = 12 + 16 * i;
    if (String.fromCharCodes(bytes.sublist(record, record + 4)) == 'cmap') {
      cmap = u32(record + 8);
    }
  }
  final found = <int>{};
  for (var i = 0; i < u16(cmap + 2); i++) {
    final sub = cmap + u32(cmap + 4 + 8 * i + 4);
    switch (u16(sub)) {
      case 4:
        final segments = u16(sub + 6) ~/ 2;
        for (var s = 0; s < segments; s++) {
          final end = u16(sub + 14 + 2 * s);
          final start = u16(sub + 16 + 2 * segments + 2 * s);
          for (var c = start; c <= end && c != 0xFFFF; c++) {
            found.add(c);
          }
        }
      case 12:
        for (var g = 0; g < u32(sub + 12); g++) {
          final group = sub + 16 + 12 * g;
          for (var c = u32(group); c <= u32(group + 4); c++) {
            found.add(c);
          }
        }
    }
  }
  return found;
}

Map<String, Color> _materialColorRoles(ColorScheme scheme) => {
  'primary': scheme.primary,
  'onPrimary': scheme.onPrimary,
  'primaryContainer': scheme.primaryContainer,
  'onPrimaryContainer': scheme.onPrimaryContainer,
  'primaryFixed': scheme.primaryFixed,
  'primaryFixedDim': scheme.primaryFixedDim,
  'onPrimaryFixed': scheme.onPrimaryFixed,
  'onPrimaryFixedVariant': scheme.onPrimaryFixedVariant,
  'secondary': scheme.secondary,
  'onSecondary': scheme.onSecondary,
  'secondaryContainer': scheme.secondaryContainer,
  'onSecondaryContainer': scheme.onSecondaryContainer,
  'secondaryFixed': scheme.secondaryFixed,
  'secondaryFixedDim': scheme.secondaryFixedDim,
  'onSecondaryFixed': scheme.onSecondaryFixed,
  'onSecondaryFixedVariant': scheme.onSecondaryFixedVariant,
  'tertiary': scheme.tertiary,
  'onTertiary': scheme.onTertiary,
  'tertiaryContainer': scheme.tertiaryContainer,
  'onTertiaryContainer': scheme.onTertiaryContainer,
  'tertiaryFixed': scheme.tertiaryFixed,
  'tertiaryFixedDim': scheme.tertiaryFixedDim,
  'onTertiaryFixed': scheme.onTertiaryFixed,
  'onTertiaryFixedVariant': scheme.onTertiaryFixedVariant,
  'error': scheme.error,
  'onError': scheme.onError,
  'errorContainer': scheme.errorContainer,
  'onErrorContainer': scheme.onErrorContainer,
  'surface': scheme.surface,
  'onSurface': scheme.onSurface,
  'surfaceDim': scheme.surfaceDim,
  'surfaceBright': scheme.surfaceBright,
  'surfaceContainerLowest': scheme.surfaceContainerLowest,
  'surfaceContainerLow': scheme.surfaceContainerLow,
  'surfaceContainer': scheme.surfaceContainer,
  'surfaceContainerHigh': scheme.surfaceContainerHigh,
  'surfaceContainerHighest': scheme.surfaceContainerHighest,
  'onSurfaceVariant': scheme.onSurfaceVariant,
  'outline': scheme.outline,
  'outlineVariant': scheme.outlineVariant,
  'shadow': scheme.shadow,
  'scrim': scheme.scrim,
  'inverseSurface': scheme.inverseSurface,
  'onInverseSurface': scheme.onInverseSurface,
  'inversePrimary': scheme.inversePrimary,
  'surfaceTint': scheme.surfaceTint,
};

double _contrast(Color foreground, Color background) {
  final light = foreground.computeLuminance();
  final dark = background.computeLuminance();
  final lighter = light > dark ? light : dark;
  final darker = light > dark ? dark : light;
  return (lighter + 0.05) / (darker + 0.05);
}

bool _isCyanOrTeal(Color color) {
  final hsl = HSLColor.fromColor(color);
  return hsl.saturation > 0.12 && hsl.hue >= 130 && hsl.hue <= 200;
}
