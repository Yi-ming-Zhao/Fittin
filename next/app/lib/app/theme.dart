/// The look of the logger prototype (`fittin-logger-prototype/app.css`): dark by default,
/// one accent colour (amber), big tabular numerals, 48 px targets.
library;

import 'package:material_ui/material_ui.dart';

@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.outer,
    required this.bg,
    required this.s1,
    required this.s2,
    required this.s3,
    required this.line,
    required this.tx,
    required this.tx2,
    required this.tx3,
    required this.ac,
    required this.acInk,
    required this.acTx,
    required this.acSoft,
    required this.acLine,
    required this.bad,
    required this.snackBg,
    required this.snackTx,
    required this.snackAc,
    required this.scrim,
  });

  final Color outer, bg, s1, s2, s3, line, tx, tx2, tx3;
  final Color ac, acInk, acTx, acSoft, acLine, bad, snackBg, snackTx, snackAc, scrim;

  static const dark = Palette(
    outer: Color(0xFF050506),
    bg: Color(0xFF0D0E10),
    s1: Color(0xFF16181B),
    s2: Color(0xFF23262B),
    s3: Color(0xFF30343A),
    line: Color(0xFF2A2E34),
    tx: Color(0xFFF3F4F6),
    tx2: Color(0xFFB0B6BE),
    tx3: Color(0xFF7A818A),
    ac: Color(0xFFFFB224),
    acInk: Color(0xFF1D1300),
    acTx: Color(0xFFFFC04D),
    acSoft: Color(0x21FFB224),
    acLine: Color(0x8CFFB224),
    bad: Color(0xFFFF7A6E),
    snackBg: Color(0xFFF3F4F6),
    snackTx: Color(0xFF111214),
    snackAc: Color(0xFF8A5200),
    scrim: Color(0x99000000),
  );

  static const light = Palette(
    outer: Color(0xFFD6D6D1),
    bg: Color(0xFFF4F4F2),
    s1: Color(0xFFFFFFFF),
    s2: Color(0xFFEBEBE7),
    s3: Color(0xFFDCDCD7),
    line: Color(0xFFD9D9D4),
    tx: Color(0xFF121315),
    tx2: Color(0xFF4B5057),
    tx3: Color(0xFF7D8289),
    ac: Color(0xFFF2A20C),
    acInk: Color(0xFF1D1300),
    acTx: Color(0xFF8A5000),
    acSoft: Color(0x29F2A20C),
    acLine: Color(0x99B06E00),
    bad: Color(0xFFB3261E),
    snackBg: Color(0xFF1B1C1F),
    snackTx: Color(0xFFFFFFFF),
    snackAc: Color(0xFFFFB224),
    scrim: Color(0x66000000),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) => t < 0.5 || other == null ? this : other;
}

/// Numerals that do not jump about when they change.
const tabular = [FontFeature.tabularFigures()];

/// The widest the app gets; on a wide screen it is a column in the middle.
const columnWidth = 440.0;

ThemeData buildTheme({required bool dark}) {
  final p = dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: p.ac,
    onPrimary: p.acInk,
    secondary: p.ac,
    onSecondary: p.acInk,
    error: p.bad,
    onError: Colors.white,
    surface: p.bg,
    onSurface: p.tx,
    surfaceContainerLowest: p.bg,
    surfaceContainerLow: p.s1,
    surfaceContainer: p.s1,
    surfaceContainerHigh: p.s2,
    surfaceContainerHighest: p.s3,
    onSurfaceVariant: p.tx2,
    outline: p.line,
    outlineVariant: p.line,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: scheme.brightness,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const label = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.line,
    extensions: [p],
    textTheme: base.textTheme.apply(bodyColor: p.tx, displayColor: p.tx),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.tx,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: p.line)),
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.tx),
      iconTheme: IconThemeData(color: p.tx2),
      actionsIconTheme: IconThemeData(color: p.tx2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.ac,
        foregroundColor: p.acInk,
        disabledBackgroundColor: p.s2,
        minimumSize: const Size(48, 48),
        shape: shape,
        textStyle: label.copyWith(fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.tx,
        side: BorderSide(color: p.line, width: 1.5),
        minimumSize: const Size(48, 48),
        shape: shape,
        textStyle: label,
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.acTx,
        minimumSize: const Size(48, 48),
        shape: shape,
        textStyle: label,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: p.tx2,
        minimumSize: const Size(48, 48),
        shape: shape,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.s1,
      modalBackgroundColor: p.s1,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: p.scrim,
      showDragHandle: false,
      constraints: const BoxConstraints(maxWidth: columnWidth),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.s1,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.snackBg,
      contentTextStyle: TextStyle(color: p.snackTx, fontSize: 15, fontWeight: FontWeight.w600),
      actionTextColor: p.snackAc,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.ac),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.s2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      hintStyle: TextStyle(color: p.tx3),
    ),
  );
}

extension PaletteOf on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>() ?? Palette.dark;
}
