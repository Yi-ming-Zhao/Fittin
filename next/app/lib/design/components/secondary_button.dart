/// The quieter action next to a primary one: a hairline pill, 56 px (48 when compact).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

/// The quieter action next to a primary one: a hairline pill.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = Targets.gym,
    this.expand = true,
    this.danger = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final bool expand;

  /// Destructive: the label and hairline in `danger`.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final enabled = onPressed != null;
    final ink = !enabled
        ? t.fgFaint
        : danger
        ? t.danger
        : t.fg;
    final line = !enabled
        ? t.borderSubtle
        : danger
        ? t.danger.withValues(alpha: 0.55)
        : t.cardHairline;
    return Pressable(
      onTap: onPressed,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.pill),
      pressedScale: 0.98,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: Container(
        constraints: BoxConstraints(minHeight: height, minWidth: height),
        padding: const EdgeInsets.symmetric(horizontal: Space.x5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: line, width: 1),
        ),
        child: Center(
          widthFactor: expand ? null : 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: danger ? ink : t.fgDim),
                const SizedBox(width: Space.x2),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
