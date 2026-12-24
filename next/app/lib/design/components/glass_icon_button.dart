/// A 44 px round glass button (in a 48 px touch area): back, calendar, share, close
/// (1.6 `GlassActionButton`). An optional dot marks something unread.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'glass.dart';
import 'pressable.dart';

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.active = false,
    this.dot = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// The icon in the accent (e.g. a filter that is on).
  final bool active;

  /// A small accent dot at the top right (e.g. unread milestones).
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onPressed != null;
    return Pressable(
      onTap: onPressed,
      tooltip: tooltip,
      semanticLabel: tooltip,
      excludeChildSemantics: true,
      overlay: false,
      pressedScale: 0.92,
      haptic: Haptic.selection,
      child: SizedBox.square(
        dimension: Targets.min,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox.square(
                dimension: 44,
                child: GlassSurface(
                  frosted: false,
                  borderRadius: BorderRadius.circular(22),
                  child: Center(
                    child: Icon(
                      icon,
                      size: 20,
                      color: !enabled
                          ? t.fgFaint
                          : active
                          ? t.accent
                          : t.fg.withValues(alpha: 0.86),
                    ),
                  ),
                ),
              ),
              if (dot)
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: t.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.bg, width: 1.5),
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
