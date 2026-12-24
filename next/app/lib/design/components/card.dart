/// A card, drawn as in 1.6 (`DashboardSurfaceCard`): a hairline of `borderHi` at full
/// strength around the canvas, no fill. A highlighted card (the hero of Today, the
/// selected plan) fills with `surface` at 0.6 × the glass opacity over a blur of 20.
/// Radius 18, padding 18. Tappable cards press in.
library;

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'glass.dart';
import 'pressable.dart';

/// [bordered] is the card of every screen; [flat] (solid, no line) and [glass] are for
/// things that float: sheets, overlays, the set card.
enum CardStyle { bordered, flat, glass }

class FittinCard extends StatelessWidget {
  const FittinCard({
    super.key,
    required this.child,
    this.style = CardStyle.bordered,
    this.padding = const EdgeInsets.all(Space.card),
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.highlight = false,
    this.selected = false,
    this.glow = false,
    this.radius = Radii.card,
  });

  final Widget child;
  final CardStyle style;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  /// The 1.6 highlight: a translucent `surface` fill over a blur.
  final bool highlight;

  /// The open workout, the active plan: the highlight fill and an accent hairline.
  final bool selected;

  /// A faint accent glow in the top-right corner, over the highlight fill (the hero
  /// card of Today).
  final bool glow;
  final double radius;

  /// The highlight fill: `surface` at 0.6 × the glass opacity (clamped 0.35–1), as 1.6.
  static Color highlightFill(BuildContext context) {
    final design = context.design;
    return design.tokens.surface.withValues(
      alpha: 0.6 * design.glassOpacity.clamp(Glass.minOpacity, Glass.maxOpacity),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = BorderRadius.circular(radius);
    final line = hairline(context);
    final filled = highlight || selected || glow;
    // The glow lies between the fill and the content, so text keeps its colour.
    final content = glow
        ? Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: shape,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(1.05, -1.1),
                          radius: 1.15,
                          colors: [
                            t.accent.withValues(alpha: t.isDark ? 0.14 : 0.08),
                            t.accent.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          )
        : Padding(padding: padding, child: child);
    final border = Border.all(
      color: selected ? t.accent.withValues(alpha: 0.6) : t.cardHairline,
      width: line,
    );
    final Widget card;
    switch (style) {
      case CardStyle.glass:
        card = GlassSurface(
          borderRadius: shape,
          tint: selected ? t.accent.withValues(alpha: 0.6) : null,
          child: content,
        );
      case CardStyle.flat:
        card = DecoratedBox(
          decoration: BoxDecoration(
            color: t.surfaceSolid,
            borderRadius: shape,
            border: selected ? border : null,
          ),
          child: content,
        );
      case CardStyle.bordered:
        final box = DecoratedBox(
          decoration: BoxDecoration(
            color: filled ? highlightFill(context) : null,
            borderRadius: shape,
            border: border,
          ),
          child: content,
        );
        // Only a filled card blurs what lies behind it; a line-drawn card has nothing
        // to frost, and a blur per card is costly on the web.
        card = filled
            ? ClipRRect(
                borderRadius: shape,
                child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), child: box),
              )
            : box;
    }
    if (onTap == null && onLongPress == null) {
      return semanticLabel == null ? card : Semantics(label: semanticLabel, child: card);
    }
    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: shape,
      semanticLabel: semanticLabel,
      child: card,
    );
  }
}
