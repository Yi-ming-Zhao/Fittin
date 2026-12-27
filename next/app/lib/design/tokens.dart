/// The semantic roles of the design (DESIGN.md §2): ported unchanged from 1.6
/// `presentation/theme/fittin_theme.dart`, plus the space, shape, glass and motion
/// constants that every component shares. Screens use these roles, never raw colours.
library;

import 'package:material_ui/material_ui.dart';

/// Stable identifiers persisted for the eight curated palettes.
enum FittinPaletteId {
  obsidianBrass,
  midnightCobalt,
  bordeauxVelvet,
  porcelainInk,
  espressoEmber,
  graphiteOrchid,
  inkSaffron,
  oliveManuscript,
}

extension FittinPaletteIdStorage on FittinPaletteId {
  /// Do not change these values without a migration of the prefs.
  String get storageKey => switch (this) {
    FittinPaletteId.obsidianBrass => 'obsidianBrass',
    FittinPaletteId.midnightCobalt => 'midnightCobalt',
    FittinPaletteId.bordeauxVelvet => 'bordeauxVelvet',
    FittinPaletteId.porcelainInk => 'porcelainInk',
    FittinPaletteId.espressoEmber => 'espressoEmber',
    FittinPaletteId.graphiteOrchid => 'graphiteOrchid',
    FittinPaletteId.inkSaffron => 'inkSaffron',
    FittinPaletteId.oliveManuscript => 'oliveManuscript',
  };
}

enum FittinChartStyle { step, linear, smooth, area }

/// The complete set of semantic roles of one palette (1.6 `FittinTheme`).
@immutable
class FittinTheme {
  const FittinTheme({
    required this.paletteId,
    required this.brightness,
    required this.bg,
    required this.bgDeep,
    required this.surface,
    required this.surfaceSolid,
    required this.surfaceHi,
    required this.surfaceSelected,
    required this.fg,
    required this.fgDim,
    required this.fgMuted,
    required this.fgFaint,
    required this.fgInverse,
    required this.borderSubtle,
    required this.border,
    required this.borderHi,
    required this.divider,
    required this.focusRing,
    required this.shadowSoft,
    required this.shadowStrong,
    required this.scrim,
    required this.accent,
    required this.accentInk,
    required this.accentDim,
    required this.accentPressed,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.danger,
    required this.dangerSubtle,
    required this.info,
    required this.infoSubtle,
    required this.restWithin,
    required this.restOver,
    required this.setCompleted,
    required this.setSkipped,
    required this.setCurrent,
    required this.setUpcoming,
    required this.gestureLog,
    required this.gestureSkip,
    required this.gestureNavigate,
    required this.chartGrid,
    required this.chartAxis,
    required this.chartLabel,
    required this.chartSelection,
    required this.chartTooltip,
    required this.chartSeries,
    required this.anatomyBase,
    required this.anatomyStroke,
    required this.anatomyInactive,
    required this.anatomySelected,
    required this.loadLow,
    required this.loadHigh,
    required this.pressedOverlay,
    required this.selectedOverlay,
    required this.disabledOverlay,
    required this.displayFontFamily,
    required this.uiFontFamily,
    required this.numFontFamily,
    required this.displayWeight,
    required this.numWeight,
    required this.chartStyle,
    required this.radius,
    required this.radiusSm,
    required this.pad,
    required this.gap,
    this.customId,
  });

  final FittinPaletteId paletteId;

  /// The id of the custom palette this theme was made from, or null for a built-in one.
  final String? customId;
  final Brightness brightness;

  // Canvas and surfaces.
  final Color bg;
  final Color bgDeep;
  final Color surface;
  final Color surfaceSolid;
  final Color surfaceHi;
  final Color surfaceSelected;

  // Content.
  final Color fg;
  final Color fgDim;
  final Color fgMuted;
  final Color fgFaint;
  final Color fgInverse;

  // Structure and elevation.
  final Color borderSubtle;
  final Color border;
  final Color borderHi;
  final Color divider;
  final Color focusRing;
  final Color shadowSoft;
  final Color shadowStrong;
  final Color scrim;

  // The one accent.
  final Color accent;
  final Color accentInk;
  final Color accentDim;
  final Color accentPressed;

  // Status.
  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  final Color danger;
  final Color dangerSubtle;
  final Color info;
  final Color infoSubtle;

  // The rest between sets: until the planned rest is over, and after it.
  final Color restWithin;
  final Color restOver;

  // Sets and gestures.
  final Color setCompleted;
  final Color setSkipped;
  final Color setCurrent;
  final Color setUpcoming;
  final Color gestureLog;
  final Color gestureSkip;
  final Color gestureNavigate;

  // Charts.
  final Color chartGrid;
  final Color chartAxis;
  final Color chartLabel;
  final Color chartSelection;
  final Color chartTooltip;
  final List<Color> chartSeries;

  // Anatomy and training load.
  final Color anatomyBase;
  final Color anatomyStroke;
  final Color anatomyInactive;
  final Color anatomySelected;
  final Color loadLow;
  final Color loadHigh;

  // Interaction overlays.
  final Color pressedOverlay;
  final Color selectedOverlay;
  final Color disabledOverlay;

  // Type families, shape and density.
  final String displayFontFamily;
  final String uiFontFamily;
  final String numFontFamily;
  final FontWeight displayWeight;
  final FontWeight numWeight;
  final FittinChartStyle chartStyle;
  final double radius;
  final double radiusSm;
  final double pad;
  final double gap;

  bool get isDark => brightness == Brightness.dark;

  /// The key kept in the prefs: a built-in palette's storage key or a custom id.
  String get key => customId ?? paletteId.storageKey;

  /// Material widgets resolve from the same roles (1.6, unchanged).
  ColorScheme get colorScheme {
    final onSupportingColor = brightness == Brightness.dark ? bgDeep : fgInverse;
    return ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: accentInk,
      primaryContainer: accentDim,
      onPrimaryContainer: fg,
      primaryFixed: accent,
      primaryFixedDim: accentPressed,
      onPrimaryFixed: accentInk,
      onPrimaryFixedVariant: accentInk,
      secondary: chartSeries[1],
      onSecondary: onSupportingColor,
      secondaryContainer: surfaceSelected,
      onSecondaryContainer: fg,
      secondaryFixed: chartSeries[1],
      secondaryFixedDim: chartSeries[1],
      onSecondaryFixed: onSupportingColor,
      onSecondaryFixedVariant: onSupportingColor,
      tertiary: info,
      onTertiary: onSupportingColor,
      tertiaryContainer: infoSubtle,
      onTertiaryContainer: fg,
      tertiaryFixed: info,
      tertiaryFixedDim: info,
      onTertiaryFixed: onSupportingColor,
      onTertiaryFixedVariant: onSupportingColor,
      error: danger,
      onError: brightness == Brightness.dark ? bgDeep : fgInverse,
      errorContainer: dangerSubtle,
      onErrorContainer: fg,
      surface: surfaceSolid,
      onSurface: fg,
      surfaceDim: bgDeep,
      surfaceBright: surfaceHi,
      surfaceContainerLowest: bgDeep,
      surfaceContainerLow: surface,
      surfaceContainer: surfaceSolid,
      surfaceContainerHigh: surfaceHi,
      surfaceContainerHighest: surfaceSelected,
      onSurfaceVariant: fgDim,
      outline: borderHi,
      outlineVariant: border,
      shadow: shadowStrong,
      scrim: scrim,
      inverseSurface: fg,
      onInverseSurface: bg,
      inversePrimary: accentPressed,
      surfaceTint: Colors.transparent,
    );
  }

  /// Opaque, user-facing roles checked by the palette guard tests.
  Map<String, Color> get themeableColors => {
    'canvas': bg,
    'canvasDeep': bgDeep,
    'surface': surface,
    'surfaceSolid': surfaceSolid,
    'surfaceElevated': surfaceHi,
    'surfaceSelected': surfaceSelected,
    'textPrimary': fg,
    'textSecondary': fgDim,
    'textMuted': fgMuted,
    'textDisabled': fgFaint,
    'textInverse': fgInverse,
    'borderSubtle': borderSubtle,
    'border': border,
    'borderStrong': borderHi,
    'divider': divider,
    'focusRing': focusRing,
    'accent': accent,
    'onAccent': accentInk,
    'accentContainer': accentDim,
    'accentPressed': accentPressed,
    'success': success,
    'successSubtle': successSubtle,
    'warning': warning,
    'warningSubtle': warningSubtle,
    'danger': danger,
    'dangerSubtle': dangerSubtle,
    'info': info,
    'infoSubtle': infoSubtle,
    'restWithin': restWithin,
    'restOver': restOver,
    'setCompleted': setCompleted,
    'setSkipped': setSkipped,
    'setCurrent': setCurrent,
    'setUpcoming': setUpcoming,
    'gestureLog': gestureLog,
    'gestureSkip': gestureSkip,
    'gestureNavigate': gestureNavigate,
    'chartGrid': chartGrid,
    'chartAxis': chartAxis,
    'chartLabel': chartLabel,
    'chartSelection': chartSelection,
    'chartTooltip': chartTooltip,
    for (var index = 0; index < chartSeries.length; index++)
      'chartSeries${index + 1}': chartSeries[index],
    'anatomyBase': anatomyBase,
    'anatomyStroke': anatomyStroke,
    'anatomyInactive': anatomyInactive,
    'anatomySelected': anatomySelected,
    'loadLow': loadLow,
    'loadHigh': loadHigh,
  };

  // ---- Derived roles used by the 2.0 components (DESIGN.md §2) ----

  /// The hairline of a card and of outlined controls: `borderHi` at full strength, as
  /// 1.6 drew its cards (a line on the canvas, no fill).
  Color get cardHairline => borderHi;

  /// The hairline of glass: `borderHi` at 35%.
  Color get glassHairline => borderHi.withValues(alpha: 0.35);

  /// The highlight at the top of glass: white 6% on dark palettes, black 3% on light.
  Color get glassHighlight => isDark ? const Color(0x0FFFFFFF) : const Color(0x08000000);

  /// The glow of the canvas: accent 7% top right, the second series 4% bottom left
  /// (4% and 2% on light palettes).
  Color get glowTop => accent.withValues(alpha: isDark ? 0.07 : 0.04);
  Color get glowBottom => chartSeries[1].withValues(alpha: isDark ? 0.04 : 0.02);

  /// A little ink over whatever is under it: disabled buttons and loading placeholders.
  /// (`surfaceHi` is white on the light palette, so a disabled button looked like a live one.)
  Color get inkFill => fg.withValues(alpha: isDark ? 0.07 : 0.06);
}

/// The 4-point spacing scale. Nothing else is used for gaps and padding.
abstract final class Space {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x14 = 56;

  /// Page side padding: 20, or 16 below 360 px wide.
  static double side(double width) => width < 360 ? x4 : x5;

  /// Card padding, gap between cards, gap between sections.
  static const double card = 18;
  static const double cardGap = x3;
  static const double section = x8;

  /// The widest a column of content gets.
  static const double column = 430;
}

abstract final class Radii {
  static const double card = 18;
  static const double inner = 10;
  static const double pill = 999;
  static const double setCard = 28;
  static const double sheet = 28;
}

/// Hit areas: everywhere 48, in the session 56.
abstract final class Targets {
  static const double min = 48;
  static const double gym = 56;
}

/// The hairline: 0.75 px, or 1 px on screens of a pixel ratio below 2.
double hairline(BuildContext context) =>
    (MediaQuery.maybeDevicePixelRatioOf(context) ?? 2) < 2 ? 1 : 0.75;

/// Durations and curves (DESIGN.md §2 Motion). [of] turns them off when the platform
/// asks for no animations.
abstract final class Motion {
  static const press = Duration(milliseconds: 120);
  static const small = Duration(milliseconds: 220);
  static const card = Duration(milliseconds: 320);
  static const route = Duration(milliseconds: 450);
  static const enter = Curves.easeOutQuart;
  static const leave = Curves.easeInCubic;

  static bool off(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration duration) =>
      off(context) ? Duration.zero : duration;
}

/// The glass of floating things (DESIGN.md §2 Glass).
abstract final class Glass {
  static const double blur = 24;
  static const double defaultOpacity = 0.72;
  static const double minOpacity = 0.35;
  static const double maxOpacity = 1.0;
}
