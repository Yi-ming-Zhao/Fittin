/// A card with one number: eyebrow, the number and its unit, then a change or a line of
/// context (1.6 `DashboardStatCard`). Cards side by side keep the same height.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'big_num.dart';
import 'card.dart';
import 'eyebrow.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.delta,
    this.caption,
    this.footer,
    this.onTap,
    this.roll = false,
  });

  final String label;

  /// "—" when it is not known: never a made-up 0.
  final String value;
  final String? unit;

  /// Usually a [Delta].
  final Widget? delta;
  final String? caption;

  /// Below everything, e.g. a [ProgressStrip] or pager dots.
  final Widget? footer;
  final VoidCallback? onTap;
  final bool roll;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final unknown = value == '—';
    return FittinCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Eyebrow(label),
          const SizedBox(height: Space.x3),
          BigNum(
            value,
            unit: unknown ? null : unit,
            size: NumSize.stat,
            color: unknown ? t.fgFaint : null,
            roll: roll,
          ),
          if (delta != null) ...[const SizedBox(height: Space.x2), delta!],
          if (caption != null) ...[
            SizedBox(height: delta == null ? Space.x2 : Space.x1),
            Text(
              caption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type.label.copyWith(color: t.fgMuted),
            ),
          ],
          if (footer != null) ...[const SizedBox(height: Space.x3), footer!],
        ],
      ),
    );
  }
}
