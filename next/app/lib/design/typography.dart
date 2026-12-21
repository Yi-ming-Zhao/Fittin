/// The type scale of DESIGN.md §2: six text sizes and three number sizes, in the
/// palette's families, with the axes of the variable fonts set per size, tabular figures
/// for numbers, and the rules for Chinese (no case change, no tracking).
library;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The Chinese font, bundled as a subset (see `tool/subset_cjk_font.py`).
const cjkFontFamily = 'NotoSansSC';

/// The text styles of one palette in one language.
@immutable
class FittinType {
  const FittinType._({
    required this.zh,
    required this.display,
    required this.title,
    required this.heading,
    required this.body,
    required this.label,
    required this.eyebrow,
    required this.numHero,
    required this.numStat,
    required this.numInline,
    required FittinTheme tokens,
  }) : _tokens = tokens; // ignore: prefer_initializing_formals

  factory FittinType.of(FittinTheme t, {required String language}) {
    final zh = language == 'zh';
    final mono = t.displayFontFamily.contains('Mono');
    final numMono = t.numFontFamily.contains('Mono');
    final locale = zh ? const Locale('zh', 'CN') : const Locale('en');
    TextStyle style(
      String family,
      double size,
      double line,
      FontWeight weight,
      Color color, {
      double tracking = 0,
      bool number = false,
    }) => TextStyle(
      fontFamily: family,
      fontFamilyFallback: const [cjkFontFamily],
      fontSize: size,
      height: line / size,
      leadingDistribution: TextLeadingDistribution.even,
      fontWeight: weight,
      color: color,
      letterSpacing: tracking,
      locale: locale,
      textBaseline: TextBaseline.alphabetic,
      decoration: TextDecoration.none,
      fontVariations: fontAxes(family, size, weight, number: number),
      fontFeatures: number ? const [FontFeature.tabularFigures()] : null,
    );

    // Chinese is never tracked, in either direction.
    double track(double en) => zh ? 0 : en;
    return FittinType._(
      zh: zh,
      tokens: t,
      display: style(
        t.displayFontFamily,
        34,
        38,
        t.displayWeight,
        t.fg,
        tracking: track(mono ? -0.5 : -1),
      ),
      title: style(
        t.displayFontFamily,
        26,
        30,
        t.displayWeight,
        t.fg,
        tracking: track(mono ? -0.5 : -0.8),
      ),
      heading: style(t.uiFontFamily, 17, 22, FontWeight.w600, t.fg, tracking: track(-0.2)),
      body: style(t.uiFontFamily, 15, 21, FontWeight.w400, t.fg),
      label: style(t.uiFontFamily, 13, 18, FontWeight.w500, t.fgDim),
      // Chinese eyebrows are 12/16: Han characters at 11 px lose their inner strokes.
      eyebrow: zh
          ? style(t.uiFontFamily, 12, 16, FontWeight.w600, t.fgMuted, tracking: 0.4)
          : style(t.uiFontFamily, 11, 14, FontWeight.w600, t.fgMuted, tracking: 1.6),
      numHero: style(
        t.numFontFamily,
        64,
        64,
        t.numWeight,
        t.fg,
        tracking: numMono ? -0.5 : -1.5,
        number: true,
      ),
      numStat: style(
        t.numFontFamily,
        30,
        32,
        t.numWeight,
        t.fg,
        tracking: numMono ? -0.3 : -0.8,
        number: true,
      ),
      numInline: style(t.numFontFamily, 17, 22, FontWeight.w500, t.fg, number: true),
    );
  }

  final bool zh;
  final FittinTheme _tokens;

  final TextStyle display;
  final TextStyle title;
  final TextStyle heading;
  final TextStyle body;
  final TextStyle label;
  final TextStyle eyebrow;
  final TextStyle numHero;
  final TextStyle numStat;
  final TextStyle numInline;

  /// An eyebrow's words: upper case in English, as written in Chinese.
  String eyebrowText(String text) => zh ? text : text.toUpperCase();

  /// The unit after a number in [number]'s style: 0.42 × its size (at least 11), UI
  /// font, muted, on the same baseline.
  TextStyle unitFor(TextStyle number) {
    final size = ((number.fontSize ?? 17) * 0.42).clamp(11.0, 40.0);
    return label.copyWith(
      fontSize: size,
      height: 1,
      color: _tokens.fgMuted,
      fontWeight: FontWeight.w500,
      letterSpacing: zh ? 0 : 0.2,
      fontVariations: fontAxes(_tokens.uiFontFamily, size, FontWeight.w500),
    );
  }

  /// A number style at a size the scale does not have (pad keys, glyph labels): the
  /// number family with its axes set for [size].
  TextStyle numberAt(double size, {FontWeight? weight, Color? color}) {
    final w = weight ?? _tokens.numWeight;
    return numInline.copyWith(
      fontSize: size,
      height: 1.1,
      fontWeight: w,
      color: color,
      fontVariations: fontAxes(_tokens.numFontFamily, size, w, number: true),
    );
  }
}

/// The axes of the bundled variable fonts for text of [size] and [weight]:
/// - Fraunces: weight, optical size = the font size (9–144), and for numbers SOFT 50,
///   the rounder, warmer figures of 1.6's headlines. WONK stays at its default (on).
/// - Inter: weight and optical size (14–32).
/// - Instrument Sans (400–700) and JetBrains Mono (100–800): weight.
/// - Instrument Serif is a single static style.
List<FontVariation>? fontAxes(
  String family,
  double size,
  FontWeight weight, {
  bool number = false,
}) {
  final w = weight.value.toDouble();
  return switch (family) {
    'Fraunces' => [
      FontVariation('wght', w.clamp(100, 900)),
      FontVariation('opsz', size.clamp(9, 144)),
      FontVariation('SOFT', number ? 50 : 0),
    ],
    'Inter' => [
      FontVariation('wght', w.clamp(100, 900)),
      FontVariation('opsz', size.clamp(14, 32)),
    ],
    'Instrument Sans' => [FontVariation('wght', w.clamp(400, 700))],
    'JetBrains Mono' => [FontVariation('wght', w.clamp(100, 800))],
    _ => null,
  };
}

/// Figures of one width, for numbers in text that is not set in a number style.
const tabular = [FontFeature.tabularFigures()];
