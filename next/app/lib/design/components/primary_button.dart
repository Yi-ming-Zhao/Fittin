/// The one primary action of a screen: an accent pill, 56 px tall (64 for Done in the
/// session), with a soft glow of the accent under it (1.6 `PremiumPrimaryButton`).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.height = Targets.gym,
    this.expand = true,
    this.haptic = Haptic.light,
    this.shrink = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;
  final bool expand;
  final Haptic haptic;

  /// Between other buttons: closer padding, and a label too long for its room gets smaller
  /// instead of being cut off.
  final bool shrink;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final enabled = onPressed != null && !loading;
    final ink = enabled || loading ? t.accentInk : t.fgFaint;
    final big = height >= 64;
    final text = type.label.copyWith(
      fontSize: big ? 17 : 15,
      fontWeight: FontWeight.w600,
      color: ink,
      height: 1.2,
      letterSpacing: type.zh ? 0 : 0.1,
    );
    Widget content = Row(
      mainAxisSize: expand && !shrink ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: ink),
          )
        else if (icon != null)
          Icon(icon, size: big ? 24 : 20, color: ink),
        if (loading || icon != null) const SizedBox(width: Space.x2),
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text),
        ),
      ],
    );
    if (shrink) content = FittedBox(fit: BoxFit.scaleDown, child: content);
    return Pressable(
      onTap: enabled ? onPressed : null,
      haptic: haptic,
      overlay: false,
      pressedScale: 0.98,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (context, pressed) => AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        curve: Motion.enter,
        constraints: BoxConstraints(minHeight: height, minWidth: height),
        padding: EdgeInsets.symmetric(horizontal: shrink ? Space.x4 : Space.x6),
        decoration: BoxDecoration(
          color: !(enabled || loading)
              ? t.inkFill
              : pressed
              ? t.accentPressed
              : t.accent,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: enabled || loading
              ? null
              : Border.all(color: t.borderSubtle, width: hairline(context)),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: t.accent.withValues(alpha: 0.22),
                    blurRadius: 32,
                    offset: const Offset(0, 10),
                  ),
                ]
              : const [],
        ),
        child: Center(widthFactor: expand ? null : 1, child: content),
      ),
    );
  }
}
