/// Settings and link lists: rows of 56 px (icon, label, value, chevron) grouped in one
/// card, with hairlines between them (DESIGN.md §5).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'card.dart';
import 'pressable.dart';

class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // The hairline starts where the words do.
    final icons = children.any((row) => row is! SettingsRow || row.icon != null);
    return FittinCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(
                padding: EdgeInsets.only(left: icons ? 52 : Space.x4),
                child: Container(height: hairline(context), color: t.borderSubtle),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    this.icon,
    required this.label,
    this.sub,
    this.value,
    this.trailing,
    this.onTap,
    this.danger = false,
    this.chevron = true,
  });

  final IconData? icon;
  final String label;

  /// A quieter line under the label.
  final String? sub;

  /// On the right in `fgMuted` ("kg", "3 backups"). A long one (the name of a gym) has at
  /// most half of the row and two lines.
  final String? value;

  /// Instead of the chevron (a switch, a segmented control).
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final ink = danger ? t.danger : t.fg;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Targets.gym),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Space.x4,
          sub == null ? Space.x2 : Space.x3,
          Space.x3,
          sub == null ? Space.x2 : Space.x3,
        ),
        child: LayoutBuilder(
          builder: (context, room) => Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: danger ? t.danger : t.fgDim),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: type.body.copyWith(color: ink, fontWeight: FontWeight.w500),
                    ),
                    if (sub != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub!,
                        style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                      ),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: Space.x2),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: room.maxWidth / 2),
                  child: Text(
                    value!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: type.label.copyWith(
                      color: t.fgMuted,
                      fontFeatures: type.numInline.fontFeatures,
                    ),
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: Space.x2),
                trailing!,
              ] else if (onTap != null && chevron) ...[
                const SizedBox(width: Space.x1),
                Icon(Icons.chevron_right_rounded, size: 22, color: t.fgFaint),
              ],
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return row;
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      semanticLabel: [label, ?value, ?sub].join(', '),
      // The row is one button; only a control in it is read by itself.
      excludeChildSemantics: trailing == null,
      child: row,
    );
  }
}
