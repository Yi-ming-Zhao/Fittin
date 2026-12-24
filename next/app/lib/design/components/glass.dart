/// The glass of floating things: the tab bar, sheets, dialogs, toasts and the session's
/// set card (DESIGN.md §2 Glass). The opacity is the lifter's (Me → Appearance).
library;

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(Radii.card)),
    this.padding = EdgeInsets.zero,
    this.floating = false,
    this.bordered = true,
    this.frosted = true,
    this.tint,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  /// A soft shadow under it, for things that float over content (tab bar, toast).
  final bool floating;
  final bool bordered;

  /// Blurs what lies behind. Only for a surface that floats over content that scrolls or
  /// shows under it (tab bar, sheet, pinned bar): the phone redraws the blur in every frame.
  /// Without it the glass is mixed with the canvas, which looks the same over the canvas.
  final bool frosted;

  /// Replaces the hairline colour, e.g. while the set card is dragged toward a gesture.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final see = t.surfaceSolid.withValues(alpha: design.glassOpacity);
    final fill = DecoratedBox(
      decoration: BoxDecoration(color: frosted ? see : Color.alphaBlend(see, t.bg)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [t.glassHighlight, t.glassHighlight.withValues(alpha: 0)],
            stops: const [0, 0.4],
          ),
          border: bordered
              ? Border.all(color: tint ?? t.glassHairline, width: hairline(context))
              : null,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
    final glass = ClipRRect(
      borderRadius: borderRadius,
      child: frosted
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: Glass.blur, sigmaY: Glass.blur),
              child: fill,
            )
          : fill,
    );
    if (!floating) return glass;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: t.shadowSoft.withValues(alpha: t.isDark ? 0.45 : 0.10),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: glass,
    );
  }
}
