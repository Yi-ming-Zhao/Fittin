/// The bottom of the session, always at the same place: undo, the one thing to do now, and
/// everything else behind ⋯.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';
import 'primary_button.dart';

class SessionDock extends StatelessWidget {
  const SessionDock({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.primaryKey,
    required this.undoLabel,
    this.onUndo,
    required this.moreLabel,
    this.onMore,
  });

  /// What the one button does now: "Log set", "Enter reps", "Next set".
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Key? primaryKey;

  final String undoLabel;

  /// Null when there is nothing to undo: dimmed, at its place.
  final VoidCallback? onUndo;
  final String moreLabel;
  final VoidCallback? onMore;

  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final gap = SizedBox(width: box.maxWidth < 320 ? Space.x2 : Space.x3);
          return Row(
            children: [
              _Side(
                key: const Key('dock-undo'),
                icon: Icons.undo_rounded,
                label: undoLabel,
                onTap: onUndo,
              ),
              gap,
              Expanded(
                child: PrimaryButton(
                  key: primaryKey,
                  height: height,
                  label: label,
                  icon: icon,
                  shrink: true,
                  haptic: Haptic.none,
                  onPressed: onPressed,
                ),
              ),
              gap,
              _Side(
                key: const Key('dock-more'),
                icon: Icons.more_horiz_rounded,
                label: moreLabel,
                onTap: onMore,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({super.key, required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.pill),
      pressedScale: 0.93,
      tooltip: label,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        width: Targets.gym,
        height: Targets.gym,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: enabled ? t.border : t.borderSubtle, width: 1),
        ),
        child: Icon(icon, size: 24, color: enabled ? t.fg : t.fgFaint.withValues(alpha: 0.6)),
      ),
    );
  }
}
