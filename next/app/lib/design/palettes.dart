/// The eight curated palettes of 1.6, unchanged in value, and the custom palettes a
/// lifter makes (1.6 `fittin_theme.dart` and `domain/models/custom_theme_palette.dart`).
/// Also the fixed colours of physical equipment and of exported artwork, which do not
/// follow the palette.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Every palette, by id. The only palette lookup of the app.
abstract final class FittinPaletteRegistry {
  static const FittinPaletteId defaultId = FittinPaletteId.obsidianBrass;

  static final Map<FittinPaletteId, FittinTheme> entries = Map.unmodifiable({
    FittinPaletteId.obsidianBrass: _obsidianBrass,
    FittinPaletteId.midnightCobalt: _midnightCobalt,
    FittinPaletteId.bordeauxVelvet: _bordeauxVelvet,
    FittinPaletteId.porcelainInk: _porcelainInk,
    FittinPaletteId.espressoEmber: _espressoEmber,
    FittinPaletteId.graphiteOrchid: _graphiteOrchid,
    FittinPaletteId.inkSaffron: _inkSaffron,
    FittinPaletteId.oliveManuscript: _oliveManuscript,
  });

  static List<FittinPaletteId> get ids => List.unmodifiable(entries.keys);

  static FittinTheme themeOf(FittinPaletteId id) => entries[id]!;

  /// The id kept under [storedValue], or the default for anything else.
  static FittinPaletteId decode(String? storedValue) => tryDecode(storedValue) ?? defaultId;

  static FittinPaletteId? tryDecode(String? storedValue) {
    for (final id in FittinPaletteId.values) {
      if (id.storageKey == storedValue) return id;
    }
    return null;
  }
}

FittinTheme _darkPalette({
  required FittinPaletteId id,
  required Color bg,
  required Color bgDeep,
  required Color surface,
  required Color surfaceSolid,
  required Color surfaceHi,
  required Color surfaceSelected,
  required Color fg,
  required Color fgDim,
  required Color fgMuted,
  required Color fgFaint,
  required Color borderSubtle,
  required Color border,
  required Color borderHi,
  required Color accent,
  required Color accentInk,
  required Color accentDim,
  required Color accentPressed,
  required Color success,
  required Color successSubtle,
  required Color warning,
  required Color warningSubtle,
  required Color danger,
  required Color dangerSubtle,
  required Color info,
  required Color infoSubtle,
  required Color restWithin,
  required Color restOver,
  required List<Color> chartSeries,
  required Color anatomyBase,
  required Color anatomyStroke,
  required Color anatomyInactive,
  required Color anatomySelected,
  required Color loadLow,
  required Color loadHigh,
  String displayFontFamily = 'Fraunces',
  String numFontFamily = 'Fraunces',
}) => FittinTheme(
  paletteId: id,
  brightness: Brightness.dark,
  bg: bg,
  bgDeep: bgDeep,
  surface: surface,
  surfaceSolid: surfaceSolid,
  surfaceHi: surfaceHi,
  surfaceSelected: surfaceSelected,
  fg: fg,
  fgDim: fgDim,
  fgMuted: fgMuted,
  fgFaint: fgFaint,
  fgInverse: bgDeep,
  borderSubtle: borderSubtle,
  border: border,
  borderHi: borderHi,
  divider: borderSubtle,
  focusRing: accent,
  shadowSoft: const Color(0x52000000),
  shadowStrong: const Color(0xA6000000),
  scrim: const Color(0xC2000000),
  accent: accent,
  accentInk: accentInk,
  accentDim: accentDim,
  accentPressed: accentPressed,
  success: success,
  successSubtle: successSubtle,
  warning: warning,
  warningSubtle: warningSubtle,
  danger: danger,
  dangerSubtle: dangerSubtle,
  info: info,
  infoSubtle: infoSubtle,
  restWithin: restWithin,
  restOver: restOver,
  setCompleted: success,
  setSkipped: danger,
  setCurrent: accent,
  setUpcoming: fgMuted,
  gestureLog: success,
  gestureSkip: danger,
  gestureNavigate: info,
  chartGrid: borderSubtle,
  chartAxis: borderHi,
  chartLabel: fgDim,
  chartSelection: accent,
  chartTooltip: surfaceHi,
  chartSeries: List.unmodifiable(chartSeries),
  anatomyBase: anatomyBase,
  anatomyStroke: anatomyStroke,
  anatomyInactive: anatomyInactive,
  anatomySelected: anatomySelected,
  loadLow: loadLow,
  loadHigh: loadHigh,
  pressedOverlay: const Color(0x14FFFFFF),
  selectedOverlay: accent.withValues(alpha: 0.14),
  disabledOverlay: const Color(0x0FFFFFFF),
  displayFontFamily: displayFontFamily,
  uiFontFamily: 'Inter',
  numFontFamily: numFontFamily,
  displayWeight: FontWeight.w500,
  numWeight: FontWeight.w500,
  chartStyle: FittinChartStyle.smooth,
  radius: 18,
  radiusSm: 10,
  pad: 18,
  gap: 12,
);

final _obsidianBrass = _darkPalette(
  id: FittinPaletteId.obsidianBrass,
  bg: const Color(0xFF090806),
  bgDeep: const Color(0xFF050403),
  surface: const Color(0xFF12100D),
  surfaceSolid: const Color(0xFF171512),
  surfaceHi: const Color(0xFF211E19),
  surfaceSelected: const Color(0xFF2B251C),
  fg: const Color(0xFFF7F1E5),
  fgDim: const Color(0xFFC9C0B1),
  fgMuted: const Color(0xFF9A9082),
  fgFaint: const Color(0xFF736B61),
  borderSubtle: const Color(0xFF332F28),
  border: const Color(0xFF4E473B),
  borderHi: const Color(0xFF9A845E),
  accent: const Color(0xFFD8B56B),
  accentInk: const Color(0xFF181108),
  accentDim: const Color(0xFF3B3020),
  accentPressed: const Color(0xFFC29D54),
  success: const Color(0xFF91C979),
  successSubtle: const Color(0xFF21351C),
  warning: const Color(0xFFE0B45E),
  warningSubtle: const Color(0xFF3C2E16),
  danger: const Color(0xFFE07B72),
  dangerSubtle: const Color(0xFF40201D),
  info: const Color(0xFFA58AD5),
  infoSubtle: const Color(0xFF2B2340),
  restWithin: const Color(0xFF86CC6E),
  restOver: const Color(0xFFF08B4C),
  chartSeries: const [
    Color(0xFFD8B56B),
    Color(0xFFA58AD5),
    Color(0xFFE07B91),
    Color(0xFF7396CE),
    Color(0xFFDF8B55),
    Color(0xFF9AC06B),
  ],
  anatomyBase: const Color(0xFF2A2621),
  anatomyStroke: const Color(0xFF8B7F70),
  anatomyInactive: const Color(0xFF403A32),
  anatomySelected: const Color(0xFFF0C879),
  loadLow: const Color(0xFF6E4D3A),
  loadHigh: const Color(0xFFF19A57),
);

final _midnightCobalt = _darkPalette(
  id: FittinPaletteId.midnightCobalt,
  bg: const Color(0xFF070A12),
  bgDeep: const Color(0xFF03050B),
  surface: const Color(0xFF0C1220),
  surfaceSolid: const Color(0xFF101829),
  surfaceHi: const Color(0xFF18243A),
  surfaceSelected: const Color(0xFF233351),
  fg: const Color(0xFFF4F7FF),
  fgDim: const Color(0xFFC5CDE0),
  fgMuted: const Color(0xFF929DB8),
  fgFaint: const Color(0xFF69748F),
  borderSubtle: const Color(0xFF25324B),
  border: const Color(0xFF3A4B6A),
  borderHi: const Color(0xFF829DD0),
  accent: const Color(0xFF8FB4FF),
  accentInk: const Color(0xFF071020),
  accentDim: const Color(0xFF1C335C),
  accentPressed: const Color(0xFF76A0EF),
  success: const Color(0xFF91C97B),
  successSubtle: const Color(0xFF20351E),
  warning: const Color(0xFFE8B85E),
  warningSubtle: const Color(0xFF3A2D16),
  danger: const Color(0xFFEA817A),
  dangerSubtle: const Color(0xFF401E21),
  info: const Color(0xFFC6A7FF),
  infoSubtle: const Color(0xFF30264F),
  restWithin: const Color(0xFF91C97B),
  restOver: const Color(0xFFF0A050),
  chartSeries: const [
    Color(0xFF8FB4FF),
    Color(0xFFC6A7FF),
    Color(0xFFF095B1),
    Color(0xFFE7B35E),
    Color(0xFF8FC478),
    Color(0xFFDE8560),
  ],
  anatomyBase: const Color(0xFF20283A),
  anatomyStroke: const Color(0xFF8290AD),
  anatomyInactive: const Color(0xFF34415B),
  anatomySelected: const Color(0xFFA9C4FF),
  loadLow: const Color(0xFF574766),
  loadHigh: const Color(0xFFE18475),
  displayFontFamily: 'JetBrains Mono',
  numFontFamily: 'JetBrains Mono',
);

final _bordeauxVelvet = _darkPalette(
  id: FittinPaletteId.bordeauxVelvet,
  bg: const Color(0xFF10070A),
  bgDeep: const Color(0xFF080305),
  surface: const Color(0xFF190B10),
  surfaceSolid: const Color(0xFF211117),
  surfaceHi: const Color(0xFF301820),
  surfaceSelected: const Color(0xFF43202B),
  fg: const Color(0xFFFCEFF2),
  fgDim: const Color(0xFFD7C2C7),
  fgMuted: const Color(0xFFA8878F),
  fgFaint: const Color(0xFF7A5F67),
  borderSubtle: const Color(0xFF3B222A),
  border: const Color(0xFF56313D),
  borderHi: const Color(0xFFB27684),
  accent: const Color(0xFFE3A3AF),
  accentInk: const Color(0xFF2B0C14),
  accentDim: const Color(0xFF4A2630),
  accentPressed: const Color(0xFFCF8C99),
  success: const Color(0xFFA5C77C),
  successSubtle: const Color(0xFF29351D),
  warning: const Color(0xFFD7B978),
  warningSubtle: const Color(0xFF3A2F1C),
  danger: const Color(0xFFEA7A83),
  dangerSubtle: const Color(0xFF471E27),
  info: const Color(0xFFB49DDB),
  infoSubtle: const Color(0xFF332744),
  restWithin: const Color(0xFFA5C77C),
  restOver: const Color(0xFFEBA047),
  chartSeries: const [
    Color(0xFFE3A3AF),
    Color(0xFFD7B978),
    Color(0xFFB49DDB),
    Color(0xFFE58162),
    Color(0xFF8EA9D6),
    Color(0xFFA6C47C),
  ],
  anatomyBase: const Color(0xFF362127),
  anatomyStroke: const Color(0xFF9A747D),
  anatomyInactive: const Color(0xFF57313C),
  anatomySelected: const Color(0xFFF1B7C0),
  loadLow: const Color(0xFF70414B),
  loadHigh: const Color(0xFFE98B72),
  displayFontFamily: 'Instrument Serif',
  numFontFamily: 'Instrument Sans',
);

final _porcelainInk = FittinTheme(
  paletteId: FittinPaletteId.porcelainInk,
  brightness: Brightness.light,
  bg: const Color(0xFFF3EEE5),
  bgDeep: const Color(0xFFE7DFD2),
  surface: const Color(0xFFF7F2EA),
  surfaceSolid: const Color(0xFFFBF8F2),
  surfaceHi: const Color(0xFFFFFFFF),
  surfaceSelected: const Color(0xFFF2DED7),
  fg: const Color(0xFF211D19),
  fgDim: const Color(0xFF514A43),
  fgMuted: const Color(0xFF746A61),
  fgFaint: const Color(0xFF938A81),
  fgInverse: const Color(0xFFFFFFFF),
  borderSubtle: const Color(0xFFDDD3C5),
  border: const Color(0xFFC6B9A9),
  borderHi: const Color(0xFF756657),
  divider: const Color(0xFFDDD3C5),
  focusRing: const Color(0xFF9E3A32),
  shadowSoft: const Color(0x29000000),
  shadowStrong: const Color(0x52000000),
  scrim: const Color(0x8F18130F),
  accent: const Color(0xFF9E3A32),
  accentInk: const Color(0xFFFFFFFF),
  accentDim: const Color(0xFFF0D8D2),
  accentPressed: const Color(0xFF832D27),
  success: const Color(0xFF376B37),
  successSubtle: const Color(0xFFDCEAD6),
  warning: const Color(0xFF80510C),
  warningSubtle: const Color(0xFFF1E3C1),
  danger: const Color(0xFFA33335),
  dangerSubtle: const Color(0xFFF1D6D4),
  info: const Color(0xFF294873),
  infoSubtle: const Color(0xFFD8E0EC),
  restWithin: const Color(0xFF376B37),
  restOver: const Color(0xFF8A5B00),
  setCompleted: const Color(0xFF376B37),
  setSkipped: const Color(0xFFA33335),
  setCurrent: const Color(0xFF9E3A32),
  setUpcoming: const Color(0xFF766D64),
  gestureLog: const Color(0xFF376B37),
  gestureSkip: const Color(0xFFA33335),
  gestureNavigate: const Color(0xFF294873),
  chartGrid: const Color(0xFFDDD3C5),
  chartAxis: const Color(0xFF756657),
  chartLabel: const Color(0xFF514A43),
  chartSelection: const Color(0xFF9E3A32),
  chartTooltip: const Color(0xFFFFFFFF),
  chartSeries: const [
    Color(0xFF9E3A32),
    Color(0xFF294873),
    Color(0xFF734783),
    Color(0xFF94600F),
    Color(0xFF6F5C48),
    Color(0xFF5C7633),
  ],
  anatomyBase: const Color(0xFFE4D9CB),
  anatomyStroke: const Color(0xFF756657),
  anatomyInactive: const Color(0xFFC8B9A8),
  anatomySelected: const Color(0xFF9E3A32),
  loadLow: const Color(0xFFD7AE84),
  loadHigh: const Color(0xFFB53F32),
  pressedOverlay: const Color(0x14000000),
  selectedOverlay: const Color(0x1F9E3A32),
  disabledOverlay: const Color(0x0F000000),
  displayFontFamily: 'Instrument Serif',
  uiFontFamily: 'Instrument Sans',
  numFontFamily: 'Instrument Sans',
  displayWeight: FontWeight.w500,
  numWeight: FontWeight.w600,
  chartStyle: FittinChartStyle.smooth,
  radius: 18,
  radiusSm: 10,
  pad: 18,
  gap: 12,
);

final _espressoEmber = _darkPalette(
  id: FittinPaletteId.espressoEmber,
  bg: const Color(0xFF100B08),
  bgDeep: const Color(0xFF090604),
  surface: const Color(0xFF17100B),
  surfaceSolid: const Color(0xFF20150F),
  surfaceHi: const Color(0xFF2D1E16),
  surfaceSelected: const Color(0xFF3C2619),
  fg: const Color(0xFFF7EBDD),
  fgDim: const Color(0xFFD0BEAA),
  fgMuted: const Color(0xFF9D8874),
  fgFaint: const Color(0xFF746252),
  borderSubtle: const Color(0xFF3B2A20),
  border: const Color(0xFF5A4030),
  borderHi: const Color(0xFFAC7B59),
  accent: const Color(0xFFE98A52),
  accentInk: const Color(0xFF261006),
  accentDim: const Color(0xFF4A281A),
  accentPressed: const Color(0xFFD7743F),
  success: const Color(0xFF9BC878),
  successSubtle: const Color(0xFF27351D),
  warning: const Color(0xFFE4B55D),
  warningSubtle: const Color(0xFF3C2D15),
  danger: const Color(0xFFE37B70),
  dangerSubtle: const Color(0xFF421F1A),
  info: const Color(0xFFBFA4D8),
  infoSubtle: const Color(0xFF332641),
  restWithin: const Color(0xFF9BC878),
  restOver: const Color(0xFFF0CC60),
  chartSeries: const [
    Color(0xFFE98A52),
    Color(0xFFBFA4D8),
    Color(0xFFE4B55D),
    Color(0xFFD7788B),
    Color(0xFF88A5D1),
    Color(0xFF9BC878),
  ],
  anatomyBase: const Color(0xFF33231A),
  anatomyStroke: const Color(0xFF997765),
  anatomyInactive: const Color(0xFF52392B),
  anatomySelected: const Color(0xFFF2A06E),
  loadLow: const Color(0xFF704333),
  loadHigh: const Color(0xFFF17C4B),
  displayFontFamily: 'Fraunces',
  numFontFamily: 'Instrument Sans',
);

final _graphiteOrchid = _darkPalette(
  id: FittinPaletteId.graphiteOrchid,
  bg: const Color(0xFF0D0D12),
  bgDeep: const Color(0xFF07070A),
  surface: const Color(0xFF15151C),
  surfaceSolid: const Color(0xFF1B1B24),
  surfaceHi: const Color(0xFF262532),
  surfaceSelected: const Color(0xFF342F42),
  fg: const Color(0xFFF5F1F7),
  fgDim: const Color(0xFFC8C0CC),
  fgMuted: const Color(0xFF958C9D),
  fgFaint: const Color(0xFF706878),
  borderSubtle: const Color(0xFF302E39),
  border: const Color(0xFF484452),
  borderHi: const Color(0xFF8C809B),
  accent: const Color(0xFFC6A0DF),
  accentInk: const Color(0xFF1D1026),
  accentDim: const Color(0xFF3B2948),
  accentPressed: const Color(0xFFB58BCD),
  success: const Color(0xFF9AC57B),
  successSubtle: const Color(0xFF26351F),
  warning: const Color(0xFFE1B565),
  warningSubtle: const Color(0xFF3C2E19),
  danger: const Color(0xFFE27B82),
  dangerSubtle: const Color(0xFF421F26),
  info: const Color(0xFF91A8D8),
  infoSubtle: const Color(0xFF242C45),
  restWithin: const Color(0xFF9AC57B),
  restOver: const Color(0xFFEF9E52),
  chartSeries: const [
    Color(0xFFC6A0DF),
    Color(0xFFE1A45F),
    Color(0xFFE68199),
    Color(0xFF91A8D8),
    Color(0xFFA6C27B),
    Color(0xFFD6C17B),
  ],
  anatomyBase: const Color(0xFF292731),
  anatomyStroke: const Color(0xFF8F8799),
  anatomyInactive: const Color(0xFF403C4B),
  anatomySelected: const Color(0xFFD4AFE9),
  loadLow: const Color(0xFF65455F),
  loadHigh: const Color(0xFFE48377),
  displayFontFamily: 'Instrument Serif',
  numFontFamily: 'Instrument Sans',
);

final _inkSaffron = _darkPalette(
  id: FittinPaletteId.inkSaffron,
  bg: const Color(0xFF090A0E),
  bgDeep: const Color(0xFF040509),
  surface: const Color(0xFF11131A),
  surfaceSolid: const Color(0xFF171A22),
  surfaceHi: const Color(0xFF222631),
  surfaceSelected: const Color(0xFF332E20),
  fg: const Color(0xFFF4F1E9),
  fgDim: const Color(0xFFC8C2B4),
  fgMuted: const Color(0xFF918B80),
  fgFaint: const Color(0xFF69655E),
  borderSubtle: const Color(0xFF2D3038),
  border: const Color(0xFF444854),
  borderHi: const Color(0xFF8E8D86),
  accent: const Color(0xFFE2B85D),
  accentInk: const Color(0xFF201708),
  accentDim: const Color(0xFF40351F),
  accentPressed: const Color(0xFFCCA34C),
  success: const Color(0xFF96C176),
  successSubtle: const Color(0xFF24331C),
  warning: const Color(0xFFE4AF58),
  warningSubtle: const Color(0xFF3C2B16),
  danger: const Color(0xFFE07970),
  dangerSubtle: const Color(0xFF401E1B),
  info: const Color(0xFFA58AD0),
  infoSubtle: const Color(0xFF2B2340),
  restWithin: const Color(0xFF88C86A),
  restOver: const Color(0xFFF08A48),
  chartSeries: const [
    Color(0xFFE2B85D),
    Color(0xFFA58AD0),
    Color(0xFFE07C72),
    Color(0xFF899FCB),
    Color(0xFF99BD73),
    Color(0xFFD68B57),
  ],
  anatomyBase: const Color(0xFF26272B),
  anatomyStroke: const Color(0xFF87888D),
  anatomyInactive: const Color(0xFF3B3D44),
  anatomySelected: const Color(0xFFF0C56D),
  loadLow: const Color(0xFF615047),
  loadHigh: const Color(0xFFE3885B),
  displayFontFamily: 'JetBrains Mono',
  numFontFamily: 'JetBrains Mono',
);

final _oliveManuscript = _darkPalette(
  id: FittinPaletteId.oliveManuscript,
  bg: const Color(0xFF0D0E09),
  bgDeep: const Color(0xFF070804),
  surface: const Color(0xFF15170F),
  surfaceSolid: const Color(0xFF1C1F15),
  surfaceHi: const Color(0xFF282C1D),
  surfaceSelected: const Color(0xFF353A24),
  fg: const Color(0xFFF2F0E1),
  fgDim: const Color(0xFFC5C2AD),
  fgMuted: const Color(0xFF918F7C),
  fgFaint: const Color(0xFF6C6A5B),
  borderSubtle: const Color(0xFF303326),
  border: const Color(0xFF484C38),
  borderHi: const Color(0xFF8D906E),
  accent: const Color(0xFFBEC17A),
  accentInk: const Color(0xFF171907),
  accentDim: const Color(0xFF373A20),
  accentPressed: const Color(0xFFA8AC63),
  success: const Color(0xFF8FC271),
  successSubtle: const Color(0xFF23341B),
  warning: const Color(0xFFD9B15F),
  warningSubtle: const Color(0xFF392D16),
  danger: const Color(0xFFD97870),
  dangerSubtle: const Color(0xFF3D1F1B),
  info: const Color(0xFFAA8FC9),
  infoSubtle: const Color(0xFF2E2540),
  restWithin: const Color(0xFF6CC265),
  restOver: const Color(0xFFEE955A),
  chartSeries: const [
    Color(0xFFBEC17A),
    Color(0xFFD58662),
    Color(0xFFAA8FC9),
    Color(0xFFD2AF65),
    Color(0xFF879AC1),
    Color(0xFFD47A86),
  ],
  anatomyBase: const Color(0xFF292B20),
  anatomyStroke: const Color(0xFF898B72),
  anatomyInactive: const Color(0xFF414431),
  anatomySelected: const Color(0xFFD0D38A),
  loadLow: const Color(0xFF5C5140),
  loadHigh: const Color(0xFFD9855C),
);

// The last of each is a teal, for an accent that is green itself.
const _greens = [Color(0xFF6CC265), Color(0xFFA5C77C), Color(0xFF66C7CF)];
const _darkGreens = [Color(0xFF376B37), Color(0xFF4F6A1E), Color(0xFF006C7A)];
const _ambers = [Color(0xFFF08B4C), Color(0xFFF0CC60)];
const _darkAmbers = [Color(0xFF8A5B00), Color(0xFF9C4A12)];

/// [wanted], or the first of [others] when it looks like one of [near]: the two colours of
/// the rest have to differ from each other and from the accent also in a lifter's palette.
Color _apart(Color wanted, List<Color> near, Color surface, List<Color> others) {
  bool good(Color color) =>
      contrastRatio(color, surface) >= 3 && near.every((one) => looksApart(color, one));
  return [wanted, ...others].firstWhere(good, orElse: () => wanted);
}

FittinTheme themeFromCustomPalette(CustomThemePalette palette) {
  palette.validate();
  final baseId = FittinPaletteRegistry.decode(palette.basePaletteKey);
  final base = FittinPaletteRegistry.themeOf(baseId);
  final dark = palette.brightness == Brightness.dark;
  final bg = palette.color('background');
  final surface = palette.color('surface');
  final fg = palette.color('foreground');
  final fgMuted = palette.color('mutedForeground');
  final accent = palette.color('accent');
  final accentInk = palette.color('accentInk');
  final strength = palette.color('strength');
  final cardio = palette.color('cardio');
  final success = palette.color('success');
  final warning = palette.color('warning');
  final danger = palette.color('danger');
  Color mix(Color left, Color right, double amount) => Color.lerp(left, right, amount)!;
  final surfaceHi = mix(surface, fg, dark ? 0.09 : 0.045);
  final border = mix(surface, fg, dark ? 0.22 : 0.18);
  final borderHi = mix(surface, fg, dark ? 0.48 : 0.54);
  final restWithin = _apart(success, [accent], surface, dark ? _greens : _darkGreens);
  return FittinTheme(
    paletteId: baseId,
    customId: palette.id,
    brightness: palette.brightness,
    bg: bg,
    bgDeep: mix(bg, dark ? Colors.black : fg, dark ? 0.35 : 0.06),
    surface: mix(bg, surface, 0.72),
    surfaceSolid: surface,
    surfaceHi: surfaceHi,
    surfaceSelected: mix(surface, accent, dark ? 0.18 : 0.10),
    fg: fg,
    fgDim: mix(fgMuted, fg, 0.30),
    fgMuted: fgMuted,
    fgFaint: mix(fgMuted, bg, 0.28),
    fgInverse: accentInk,
    borderSubtle: mix(surface, fg, dark ? 0.13 : 0.10),
    border: border,
    borderHi: borderHi,
    divider: mix(surface, fg, dark ? 0.13 : 0.10),
    focusRing: accent,
    shadowSoft: Colors.black.withValues(alpha: dark ? 0.32 : 0.12),
    shadowStrong: Colors.black.withValues(alpha: dark ? 0.68 : 0.28),
    scrim: Colors.black.withValues(alpha: dark ? 0.76 : 0.54),
    accent: accent,
    accentInk: accentInk,
    accentDim: mix(surface, accent, dark ? 0.22 : 0.14),
    accentPressed: mix(accent, accentInk, dark ? 0.12 : 0.16),
    success: success,
    successSubtle: mix(surface, success, dark ? 0.20 : 0.12),
    warning: warning,
    warningSubtle: mix(surface, warning, dark ? 0.20 : 0.12),
    danger: danger,
    dangerSubtle: mix(surface, danger, dark ? 0.20 : 0.12),
    info: cardio,
    infoSubtle: mix(surface, cardio, dark ? 0.18 : 0.10),
    restWithin: restWithin,
    restOver: _apart(warning, [accent, restWithin], surface, dark ? _ambers : _darkAmbers),
    setCompleted: success,
    setSkipped: danger,
    setCurrent: accent,
    setUpcoming: fgMuted,
    gestureLog: success,
    gestureSkip: danger,
    gestureNavigate: cardio,
    chartGrid: mix(surface, fg, dark ? 0.13 : 0.10),
    chartAxis: borderHi,
    chartLabel: mix(fgMuted, fg, 0.30),
    chartSelection: accent,
    chartTooltip: surfaceHi,
    chartSeries: [strength, cardio, accent, warning, danger, success],
    anatomyBase: mix(surface, fg, dark ? 0.08 : 0.12),
    anatomyStroke: borderHi,
    anatomyInactive: border,
    anatomySelected: accent,
    loadLow: mix(surface, strength, dark ? 0.28 : 0.18),
    loadHigh: strength,
    pressedOverlay: fg.withValues(alpha: dark ? 0.08 : 0.06),
    selectedOverlay: accent.withValues(alpha: dark ? 0.14 : 0.10),
    disabledOverlay: fg.withValues(alpha: 0.05),
    displayFontFamily: base.displayFontFamily,
    uiFontFamily: base.uiFontFamily,
    numFontFamily: base.numFontFamily,
    displayWeight: base.displayWeight,
    numWeight: base.numWeight,
    chartStyle: base.chartStyle,
    radius: base.radius,
    radiusSm: base.radiusSm,
    pad: base.pad,
    gap: base.gap,
  );
}

/// A palette made by the lifter: eleven roles, the rest derived (1.6, unchanged).
@immutable
class CustomThemePalette {
  CustomThemePalette({
    required this.id,
    required String name,
    required this.brightness,
    required Map<String, String> colors,
    this.basePaletteKey = 'obsidianBrass',
  }) : name = name.trim(),
       colors = Map.unmodifiable(colors) {
    validate();
  }

  static const requiredColorRoles = {
    'background',
    'surface',
    'foreground',
    'mutedForeground',
    'accent',
    'accentInk',
    'strength',
    'cardio',
    'success',
    'warning',
    'danger',
  };

  static const allowedBasePaletteKeys = {
    'obsidianBrass',
    'midnightCobalt',
    'bordeauxVelvet',
    'porcelainInk',
    'espressoEmber',
    'graphiteOrchid',
    'inkSaffron',
    'oliveManuscript',
  };

  final String id;
  final String name;
  final Brightness brightness;
  final Map<String, String> colors;
  final String basePaletteKey;

  Color color(String role) => parseHexColor(colors[role]!);

  void validate() {
    if (id.trim() != id ||
        !id.startsWith('user-palette:') ||
        id.length == 'user-palette:'.length ||
        id.length > 120) {
      throw const FormatException('Custom palette ID is invalid.');
    }
    if (name.isEmpty || name.length > 48 || RegExp(r'[\u0000-\u001F\u007F]').hasMatch(name)) {
      throw const FormatException('Custom palette name is invalid.');
    }
    if (!allowedBasePaletteKeys.contains(basePaletteKey)) {
      throw const FormatException('Custom palette base is invalid.');
    }
    if (colors.keys.toSet().length != requiredColorRoles.length ||
        !colors.keys.toSet().containsAll(requiredColorRoles)) {
      throw const FormatException('Custom palette must contain exactly the supported color roles.');
    }
    for (final entry in colors.entries) {
      if (entry.value.trim() != entry.value ||
          !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(entry.value)) {
        throw FormatException('Custom palette colors must be opaque #RRGGBB values: ${entry.key}.');
      }
      if (isFittinCyanOrTeal(parseHexColor(entry.value))) {
        throw FormatException('Cyan and teal are not allowed: ${entry.key}.');
      }
    }
    _requireContrast('foreground', 'background', 4.5);
    _requireContrast('foreground', 'surface', 4.5);
    _requireContrast('mutedForeground', 'background', 3.0);
    _requireContrast('accent', 'accentInk', 4.5);
    for (final role in const ['strength', 'cardio', 'success', 'warning', 'danger']) {
      _requireContrast(role, 'surface', 3.0);
    }
    if (colorDistance(color('strength'), color('cardio')) < 0.22) {
      throw const FormatException('Strength and cardio colors must be visually distinct.');
    }
  }

  void _requireContrast(String foreground, String background, double minimum) {
    final ratio = contrastRatio(color(foreground), color(background));
    if (ratio < minimum) {
      throw FormatException(
        '$foreground/$background contrast ${ratio.toStringAsFixed(2)} is below $minimum.',
      );
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brightness': brightness.name,
    'colors': colors,
    'basePaletteKey': basePaletteKey,
  };

  factory CustomThemePalette.fromJson(Map<String, dynamic> json) => CustomThemePalette(
    id: json['id'] as String,
    name: json['name'] as String,
    brightness: Brightness.values.byName(json['brightness'] as String),
    colors: (json['colors'] as Map).cast<String, String>(),
    basePaletteKey: json['basePaletteKey'] as String? ?? 'obsidianBrass',
  );
}

Color parseHexColor(String source) {
  final normalized = source.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$').hasMatch(normalized)) {
    throw FormatException('Invalid color value: $source.');
  }
  return Color(int.parse(normalized.length == 6 ? 'FF$normalized' : normalized, radix: 16));
}

String colorToHex(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

double contrastRatio(Color first, Color second) {
  final high = math.max(first.computeLuminance(), second.computeLuminance());
  final low = math.min(first.computeLuminance(), second.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

double colorDistance(Color first, Color second) {
  final dr = first.r - second.r;
  final dg = first.g - second.g;
  final db = first.b - second.b;
  return math.sqrt(dr * dr + dg * dg + db * db) / math.sqrt(3);
}

/// Whether an eye tells two colours apart at a glance, as lines and numbers on the same
/// ground: at least 0.095 apart in OKLab.
bool looksApart(Color first, Color second) {
  final a = _okLab(first), b = _okLab(second);
  final dl = a.$1 - b.$1, da = a.$2 - b.$2, db = a.$3 - b.$3;
  return math.sqrt(dl * dl + da * da + db * db) >= 0.095;
}

(double, double, double) _okLab(Color color) {
  double linear(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  final r = linear(color.r), g = linear(color.g), b = linear(color.b);
  double root(double x) => math.pow(x, 1 / 3).toDouble();
  final l = root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s,
  );
}

bool isFittinCyanOrTeal(Color color) {
  final hsl = HSLColor.fromColor(color);
  return hsl.saturation > 0.12 && hsl.hue >= 130 && hsl.hue <= 200;
}

/// Fixed colours of physical equipment, the same in every palette so plates are
/// recognised at a glance (1.6 `domain_color_palettes.dart`).
abstract final class OlympicEquipmentPalette {
  static const Color shaftDark = Color(0xFF5E6367);
  static const Color shaftLight = Color(0xFFE1E3E4);
  static const Color shaftMid = Color(0xFF777C80);
  static const Color sleeveDark = Color(0xFF676C70);
  static const Color sleeveLight = Color(0xFFD6D9DB);
  static const Color collar = Color(0xFFBFC3C6);

  static const Color plate25 = Color(0xFFB94A48);
  static const Color plate20 = Color(0xFF416F9F);
  static const Color plate15 = Color(0xFFC3A74A);
  static const Color plate10 = Color(0xFF4E7A45);
  static const Color plate5 = Color(0xFFD8D5CC);
  static const Color plate2_5 = Color(0xFF292A2C);
  static const Color plateNeutral = Color(0xFFA7ADB2);
  static const Color changePlate = Color(0xFF858B90);

  static const Color labelLight = Color(0xFFFFFFFF);
  static const Color labelDark = Color(0xFF17191B);
}

/// Fixed colours of exported artwork and QR codes: printable whatever the palette.
abstract final class ExportPalette {
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF111111);
  static const Color mutedInk = Color(0xFF66615A);
  static const Color rule = Color(0xFFD8D3CC);
  static const Color qrForeground = Color(0xFF000000);
  static const Color qrBackground = Color(0xFFFFFFFF);
}
