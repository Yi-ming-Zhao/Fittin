/// A text-only action: Skip next to Done, Undo in a toast, Clear. 48 px tall.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.accent = false,
    this.danger = false,
    this.height = Targets.min,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// In the accent: only when it is the screen's one primary thing to do.
  final bool accent;

  /// Deletes something.
  final bool danger;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = onPressed == null
        ? t.fgFaint
        : danger
        ? t.danger
        : accent
        ? t.accent
        : t.fgDim;
    return Pressable(
      onTap: onPressed,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.pill),
      pressedScale: 0.97,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height, minWidth: Targets.min),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: ink), const SizedBox(width: 6)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.label.copyWith(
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
