/// A pill choice: 36 px to see, 48 px to touch. Selected is `accentDim` with `accent`
/// text; unselected is a hairline with dim text (1.6 `FittinChip`).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

class FittinChip extends StatelessWidget {
  const FittinChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.number = false,
    this.minWidth = 48,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  /// The label is a number (RPE, a weight): tabular, in the number family.
  final bool number;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final enabled = onTap != null;
    final ink = !enabled
        ? t.fgFaint
        : selected
        ? t.accent
        : t.fgDim;
    final style = number
        ? type.numberAt(15, weight: FontWeight.w500, color: ink).copyWith(height: 1.2)
        : type.label.copyWith(color: ink, fontWeight: selected ? FontWeight.w600 : FontWeight.w500);
    final duration = Motion.of(context, Motion.small);
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.95,
      selected: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: Targets.min, minWidth: minWidth),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: duration,
            curve: Motion.enter,
            constraints: BoxConstraints(minHeight: 36, minWidth: minWidth),
            padding: EdgeInsets.symmetric(horizontal: number ? Space.x3 : 14, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? t.accentDim : t.accentDim.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(
                color: selected
                    ? t.accent.withValues(alpha: 0.45)
                    : (enabled ? t.border : t.borderSubtle),
                width: hairline(context),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: ink),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: style,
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
