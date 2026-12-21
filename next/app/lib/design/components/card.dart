/// A card: `surface`, a hairline of `borderHi` at 55 %, radius 18, padding 18. Tappable
/// cards press in (1.6 `FittinCard`; glass, flat and bordered).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'glass.dart';
import 'pressable.dart';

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

  /// An accent hairline: the open workout, the active plan.
  final bool selected;

  /// A faint accent glow in the top-right corner (the hero card of Today).
  final bool glow;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = BorderRadius.circular(radius);
    final line = hairline(context);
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
    final Widget card;
    if (style == CardStyle.glass) {
      card = GlassSurface(
        borderRadius: shape,
        tint: selected ? t.accent.withValues(alpha: 0.6) : null,
        child: content,
      );
    } else {
      card = DecoratedBox(
        decoration: BoxDecoration(
          color: style == CardStyle.flat ? t.surfaceSolid : t.surface,
          borderRadius: shape,
          border: style == CardStyle.flat && !selected
              ? null
              : Border.all(
                  color: selected ? t.accent.withValues(alpha: 0.6) : t.cardHairline,
                  width: line,
                ),
        ),
        child: content,
      );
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
