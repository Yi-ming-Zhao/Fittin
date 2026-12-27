/// A question in a glass card: title, a line of body, actions on the right; a destructive
/// action in `danger`.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'glass.dart';
import 'text_action.dart';
import 'pressable.dart';

@immutable
class DialogAction<T> {
  const DialogAction(this.label, this.value, {this.primary = false, this.destructive = false});

  final String label;
  final T value;
  final bool primary;
  final bool destructive;
}

Future<T?> showFittinDialog<T>(
  BuildContext context, {
  required String title,
  required String body,
  required List<DialogAction<T>> actions,
}) {
  final t = context.tokens;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: t.scrim.withValues(alpha: t.isDark ? 0.62 : 0.4),
    transitionDuration: Motion.of(context, Motion.card),
    pageBuilder: (context, _, _) => Center(
      child: FittinDialog(
        title: title,
        body: body,
        actions: [
          for (final action in actions)
            _DialogButton(action: action, onTap: () => Navigator.of(context).pop(action.value)),
        ],
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Motion.enter,
        reverseCurve: Motion.leave,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(curved), child: child),
      );
    },
  );
}

class FittinDialog extends StatelessWidget {
  const FittinDialog({super.key, required this.title, required this.body, required this.actions});

  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(Space.x6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Material(
          type: MaterialType.transparency,
          child: GlassSurface(
            // Solid: the dimmed page behind would turn a light sheet grey.
            frosted: false,
            floating: true,
            borderRadius: BorderRadius.circular(Radii.sheet - 4),
            padding: const EdgeInsets.fromLTRB(Space.x6, Space.x6, Space.x3, Space.x2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // On a small screen with large text the words scroll; the buttons stay.
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(right: Space.x3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(header: true, child: Text(title, style: type.title)),
                        const SizedBox(height: Space.x3),
                        Text(body, style: type.body.copyWith(color: t.fgDim)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.x4),
                Wrap(alignment: WrapAlignment.end, spacing: Space.x1, children: actions),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogButton<T> extends StatelessWidget {
  const _DialogButton({required this.action, required this.onTap});

  final DialogAction<T> action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (!action.destructive) {
      return TextAction(label: action.label, onPressed: onTap, accent: action.primary);
    }
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.pill),
      semanticLabel: action.label,
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min, minWidth: Targets.min),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x3),
          child: Center(
            widthFactor: 1,
            child: Text(
              action.label,
              style: context.type.label.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: t.danger,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
