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
    // A hairline starts where the words above and under it do.
    bool plain(Widget row) => row is SettingsRow && row.icon == null;
    return FittinCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(
                padding: EdgeInsets.only(
                  left: plain(children[i - 1]) || plain(children[i]) ? Space.x4 : 52,
                ),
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

  /// On the right in `fgMuted` ("kg", "3 backups"). One that is too long for the
  /// line goes under the label.
  final String? value;

  /// Instead of the chevron (a switch, a segmented control).
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  final bool chevron;

  static double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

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
          builder: (context, room) {
            final labelText = Text(
              label,
              style: type.body.copyWith(color: ink, fontWeight: FontWeight.w500),
            );
            final valueStyle = type.label.copyWith(
              color: t.fgMuted,
              fontFeatures: type.numInline.fontFeatures,
            );
            final end = trailing != null || onTap != null && chevron ? 26.0 : 0.0;
            // Side by side on one line, or the value under its label: never a word in two.
            final under =
                value != null &&
                _width(context, label, labelText.style!) + _width(context, value!, valueStyle) >
                    room.maxWidth - (icon == null ? 0 : 36) - end - Space.x3;
            return Row(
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
                      labelText,
                      if (under) ...[
                        const SizedBox(height: 2),
                        Text(
                          value!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: valueStyle,
                        ),
                      ],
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
                if (value != null && !under) ...[
                  const SizedBox(width: Space.x2),
                  Text(value!, style: valueStyle),
                ],
                if (trailing != null) ...[
                  const SizedBox(width: Space.x2),
                  trailing!,
                ] else if (onTap != null && chevron) ...[
                  const SizedBox(width: Space.x1),
                  Icon(Icons.chevron_right_rounded, size: 22, color: t.fgFaint),
                ],
              ],
            );
          },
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

/// A row that is switched on and off, the whole row at a tap.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    this.icon,
    required this.label,
    this.sub,
    required this.value,
    required this.onChanged,
  });

  final IconData? icon;
  final String label;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: SettingsRow(
        icon: icon,
        label: label,
        sub: sub,
        onTap: () => onChanged(!value),
        trailing: ExcludeSemantics(
          child: IgnorePointer(
            child: Switch(value: value, onChanged: onChanged),
          ),
        ),
      ),
    ),
  );
}
