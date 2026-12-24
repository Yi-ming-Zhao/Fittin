/// A workout in a list: a date block, its name and best sets, and how long and how much on
/// the right. Used by History, Today and the workouts put away.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'history_strings.dart';

class WorkoutRow extends StatelessWidget {
  const WorkoutRow({
    super.key,
    required this.card,
    this.onTap,
    this.withMonth = false,
    this.footer,
  });

  final WorkoutCard card;
  final VoidCallback? onTap;

  /// "21 Dec" under the number in place of the weekday: in a list without months.
  final bool withMonth;

  /// Under the row, inside the card (Restore).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = HistoryStrings(s);
    final t = context.tokens;
    final type = context.type;
    final day = at(card.startedAt);
    final title = card.title.isEmpty ? w.freeTraining : card.title;
    final duration = card.totals.duration;
    final volume = card.totals.volume;
    final facts = type.numInline.copyWith(fontSize: 14, height: 20 / 14, color: t.fgDim);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 42 * scale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${day.day}', maxLines: 1, style: type.numberAt(26).copyWith(height: 28 / 26)),
              const SizedBox(height: 2),
              Text(
                withMonth ? _month(day, s.zh) : weekdayText(s, day),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                // Tracked less than an eyebrow, to keep the block narrow.
                style: type.eyebrow.copyWith(letterSpacing: s.zh ? 0.2 : 0.8),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.heading,
                    ),
                  ),
                  if (duration != null) ...[
                    const SizedBox(width: Space.x2),
                    Text(durationText(s, duration), style: facts),
                  ],
                ],
              ),
              const SizedBox(height: Space.x1),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      _best(context),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
                    ),
                  ),
                  if (volume.value > 0) ...[
                    const SizedBox(width: Space.x2),
                    Text(volumeText(volume), style: facts.copyWith(color: t.fgMuted)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
    return FittinCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Space.x4, 14, Space.x4, 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: footer == null
            ? row
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  row,
                  const SizedBox(height: Space.x3),
                  footer!,
                ],
              ),
      ),
    );
  }

  /// The best sets of its first two exercises, which are a program's main lifts:
  /// "Squat 120 × 5 · Bench 85 × 5". Without any, how many sets were done.
  String _best(BuildContext context) {
    final s = context.s;
    final best = [
      for (final line in card.lines)
        if (line.best != null) '${line.name} ${shortSet(s, line.best!)}',
    ];
    if (best.isNotEmpty) return best.take(2).join(' · ');
    return card.lines.map((line) => line.name).take(2).join(' · ');
  }

  static String _month(DateTime day, bool zh) => zh
      ? '${day.month}月'
      : const [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ][day.month - 1];
}
