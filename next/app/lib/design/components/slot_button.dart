/// A hairline pill, 48 px tall, for actions beside each other, as between two sets. Its label
/// shrinks instead of being cut off: three of them share a row on a narrow phone.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

class SlotButton extends StatelessWidget {
  const SlotButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.height = Targets.min,
    this.accent = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  /// Something is chosen or asked for here: the accent's line and ink.
  final bool accent;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = onPressed == null
        ? t.fgFaint
        : accent
        ? t.accent
        : t.fg;
    return Pressable(
      onTap: onPressed,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.pill),
      pressedScale: 0.97,
      semanticLabel: semanticLabel ?? label,
      excludeChildSemantics: true,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: Space.x3),
        decoration: BoxDecoration(
          color: accent ? t.accentDim : t.accentDim.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(
            color: accent ? t.accent.withValues(alpha: 0.5) : t.border,
            width: hairline(context),
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: accent ? ink : t.fgDim),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: context.type.label.copyWith(
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
