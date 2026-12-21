/// A Material [ThemeData] made from the tokens, so any Material widget still on a screen
/// (buttons, menus, inputs, switches, sliders) looks like the design's own.
library;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

ThemeData buildMaterialTheme(FittinTheme t, FittinType type) {
  final scheme = t.colorScheme;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: t.brightness,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  final pill = const StadiumBorder();
  final label = type.label.copyWith(fontSize: 15, fontWeight: FontWeight.w600, height: 1.2);
  final textTheme = TextTheme(
    displayLarge: type.display,
    displayMedium: type.display,
    displaySmall: type.title,
    headlineLarge: type.display,
    headlineMedium: type.title,
    headlineSmall: type.title,
    titleLarge: type.heading.copyWith(fontSize: 20, height: 26 / 20),
    titleMedium: type.heading,
    titleSmall: type.label.copyWith(color: t.fg, fontWeight: FontWeight.w600),
    bodyLarge: type.body.copyWith(fontSize: 16, height: 22 / 16),
    bodyMedium: type.body,
    bodySmall: type.label.copyWith(fontWeight: FontWeight.w400),
    labelLarge: label,
    labelMedium: type.label,
    labelSmall: type.eyebrow,
  );
  WidgetStateProperty<Color?> overlay(Color base) => WidgetStateProperty.resolveWith(
    (states) =>
        states.contains(WidgetState.pressed) || states.contains(WidgetState.hovered) ? base : null,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: t.surfaceSolid,
    cardColor: t.surface,
    dividerColor: t.borderSubtle,
    disabledColor: t.fgFaint,
    hintColor: t.fgFaint,
    focusColor: t.focusRing.withValues(alpha: 0.24),
    hoverColor: t.pressedOverlay,
    highlightColor: t.pressedOverlay,
    splashColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    iconTheme: IconThemeData(color: t.fgDim, size: 22),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeThroughPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeThroughPageTransitionsBuilder(),
        TargetPlatform.linux: FadeThroughPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeThroughPageTransitionsBuilder(),
        TargetPlatform.windows: FadeThroughPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeThroughPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: t.fg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: type.heading,
      iconTheme: IconThemeData(color: t.fgDim),
      actionsIconTheme: IconThemeData(color: t.fgDim),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? t.surfaceHi
              : states.contains(WidgetState.pressed)
              ? t.accentPressed
              : t.accent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? t.fgFaint : t.accentInk,
        ),
        overlayColor: overlay(t.accentInk.withValues(alpha: 0.06)),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
        shape: WidgetStatePropertyAll(pill),
        textStyle: WidgetStatePropertyAll(label),
        elevation: const WidgetStatePropertyAll(0),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? t.fgFaint : t.fg,
        ),
        overlayColor: overlay(t.pressedOverlay),
        side: WidgetStatePropertyAll(BorderSide(color: t.cardHairline, width: 1)),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
        shape: WidgetStatePropertyAll(pill),
        textStyle: WidgetStatePropertyAll(label),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? t.fgFaint : t.accent,
        ),
        overlayColor: overlay(t.pressedOverlay),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
        shape: WidgetStatePropertyAll(pill),
        textStyle: WidgetStatePropertyAll(label),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? t.fgFaint : t.fgDim,
        ),
        overlayColor: overlay(t.pressedOverlay),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        shape: const WidgetStatePropertyAll(CircleBorder()),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: t.scrim.withValues(alpha: t.isDark ? 0.62 : 0.4),
      elevation: 0,
      modalElevation: 0,
      showDragHandle: false,
      constraints: const BoxConstraints(maxWidth: Space.column),
      shape: const RoundedRectangleBorder(),
      clipBehavior: Clip.none,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surfaceSolid,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: t.glassHairline),
      ),
      titleTextStyle: type.title,
      contentTextStyle: type.body.copyWith(color: t.fgDim),
      barrierColor: t.scrim.withValues(alpha: t.isDark ? 0.62 : 0.4),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.surfaceHi,
      contentTextStyle: type.label.copyWith(color: t.fg, fontSize: 15),
      actionTextColor: t.accent,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: StadiumBorder(side: BorderSide(color: t.glassHairline)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: t.surfaceHi,
        borderRadius: BorderRadius.circular(Radii.inner),
        border: Border.all(color: t.glassHairline),
      ),
      textStyle: type.label.copyWith(color: t.fg),
      waitDuration: const Duration(milliseconds: 600),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.surfaceSolid,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      textStyle: type.body,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.inner + 4),
        side: BorderSide(color: t.glassHairline),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: t.accent,
      linearTrackColor: t.borderSubtle,
      circularTrackColor: Colors.transparent,
    ),
    dividerTheme: DividerThemeData(color: t.borderSubtle, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: t.fgDim,
      textColor: t.fg,
      titleTextStyle: type.body,
      subtitleTextStyle: type.label,
      minTileHeight: 56,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? t.accentInk : t.fgMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? t.accent : Colors.transparent,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? t.accent : t.border,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: t.accent,
      inactiveTrackColor: t.borderSubtle,
      thumbColor: t.accent,
      overlayColor: t.accent.withValues(alpha: 0.12),
      trackHeight: 3,
      // The track lines up with the text above it; the thumb reaches into the padding.
      padding: EdgeInsets.zero,
      valueIndicatorColor: t.surfaceHi,
      valueIndicatorTextStyle: type.label.copyWith(color: t.fg),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? t.accent : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(t.accentInk),
      side: BorderSide(color: t.border, width: 1.5),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: t.accent,
      selectionColor: t.accent.withValues(alpha: 0.28),
      selectionHandleColor: t.accent,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: t.surface,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: type.body.copyWith(color: t.fgFaint),
      labelStyle: type.label,
      floatingLabelStyle: type.label.copyWith(color: t.accent),
      errorStyle: type.label.copyWith(color: t.danger),
      prefixIconColor: t.fgMuted,
      suffixIconColor: t.fgMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.inner + 2),
        borderSide: BorderSide(color: t.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.inner + 2),
        borderSide: BorderSide(color: t.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.inner + 2),
        borderSide: BorderSide(color: t.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.inner + 2),
        borderSide: BorderSide(color: t.danger),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(t.fgFaint.withValues(alpha: 0.5)),
      radius: const Radius.circular(4),
      thickness: const WidgetStatePropertyAll(3),
    ),
  );
}

/// Other routes: the old screen fades out, the new one fades and settles in (320 ms).
class FadeThroughPageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeThroughPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Motion.card;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.3, 1, curve: Motion.enter),
      reverseCurve: const Interval(0.3, 1, curve: Motion.leave),
    );
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(0, 0.3, curve: Curves.linear),
    );
    return FadeTransition(
      opacity: ReverseAnimation(leave),
      child: FadeTransition(
        opacity: enter,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(enter),
          child: child,
        ),
      ),
    );
  }
}
