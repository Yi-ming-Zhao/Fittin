/// Nothing here yet: a fine-line icon in a hairline circle, a heading, one line and one
/// action.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
    this.primary = false,
    this.iconColor,
    this.tag,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  /// The action is the screen's main one (accent), not a quiet one.
  final bool primary;
  final Color? iconColor;

  /// A small pill above the title ("Coming in 2.0").
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x8, horizontal: Space.x2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.surface,
              border: Border.all(color: t.cardHairline, width: hairline(context)),
            ),
            child: Icon(icon, size: 32, color: iconColor ?? t.fgDim),
          ),
          const SizedBox(height: Space.x5),
          if (tag != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(color: t.cardHairline, width: hairline(context)),
              ),
              child: Text(type.eyebrowText(tag!), style: type.eyebrow.copyWith(color: t.accent)),
            ),
            const SizedBox(height: Space.x3),
          ],
          Text(title, textAlign: TextAlign.center, style: type.heading),
          const SizedBox(height: Space.x2),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: type.body.copyWith(color: t.fgDim),
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: Space.x6),
            primary
                ? PrimaryButton(label: action!, onPressed: onAction, expand: false)
                : SecondaryButton(
                    label: action!,
                    onPressed: onAction,
                    expand: false,
                    height: Targets.min,
                  ),
          ],
        ],
      ),
    );
  }
}
