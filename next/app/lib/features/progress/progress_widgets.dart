/// What the progress pages share: changes, milestones, exercises in a list, and the notes
/// about a lift that no longer gets better.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../cardio/cardio_record_screen.dart';
import '../summary/summary_screen.dart';
import 'progress_strings.dart';

extension ProgressWords on BuildContext {
  ProgressStrings get w => ProgressStrings(s);
}

/// The week a page opens on: the last one with something in it. On a Monday this week has
/// nothing yet, and a page of zeros says nothing.
int weekToOpen<T>(List<T> weeks, bool Function(T week) done) {
  final last = weeks.lastIndexWhere(done);
  return last < 0 ? weeks.length - 1 : last;
}

/// Opens a cardio record of a day or a week.
Future<void> openCardio(BuildContext context, String id) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CardioRecordScreen(id: id)));

/// Opens the workout a number comes from.
Future<void> openWorkout(BuildContext context, String workout) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => SummaryScreen(workoutId: workout, mode: SummaryMode.record),
  ),
);

Trend trendOf(Weight change) => change.value == 0
    ? Trend.flat
    : change.value > 0
    ? Trend.up
    : Trend.down;

/// "▲ 10 kg in 30 days".
class ChangeIn30 extends StatelessWidget {
  const ChangeIn30(this.change, {super.key, this.over = true});

  final Weight change;

  /// With what it is measured over; without it only the amount.
  final bool over;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Delta(
      trendOf(change),
      weightText(Weight(value: change.value.abs(), unit: change.unit)),
      over: over ? w.in30 : null,
      overShort: over ? w.in30Short : null,
    );
  }
}

/// A day as in History: its number over the month.
class DayBlock extends StatelessWidget {
  const DayBlock(this.at_, {super.key});

  /// Milliseconds since 1970.
  final double at_;

  static double widthOf(BuildContext context) => 42 * MediaQuery.textScalerOf(context).scale(1);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = context.type;
    final day = at(at_);
    final month = shortDateText(s, day);
    return SizedBox(
      width: widthOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${day.day}', maxLines: 1, style: type.numberAt(26).copyWith(height: 28 / 26)),
          const SizedBox(height: 2),
          Text(
            s.zh ? '${day.month}月' : month.split(' ').last,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: type.eyebrow.copyWith(letterSpacing: s.zh ? 0.2 : 0.8),
          ),
        ],
      ),
    );
  }
}

/// Rows in one card with hairlines between them that begin at [inset].
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.children, this.inset = Space.card});

  final List<Widget> children;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FittinCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                Container(
                  height: hairline(context),
                  margin: EdgeInsets.only(left: inset),
                  color: t.borderSubtle,
                ),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A row of such a card: something left, two lines, something right.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    this.leading,
    required this.title,
    this.titleStyle,
    this.mark = false,
    this.sub,
    this.subLines = 1,
    this.trailing,
    this.chevron = false,
    this.onTap,
    this.semanticLabel,
  });

  final Widget? leading;
  final String title;
  final TextStyle? titleStyle;

  /// A dot of the accent before the title: something new.
  final bool mark;
  final String? sub;
  final int subLines;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: EdgeInsets.fromLTRB(Space.x4, 10, chevron ? Space.x3 : Space.x4, 10),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: Space.x3)],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (mark) ...[
                        Semantics(
                          label: context.w.newMark,
                          child: Container(
                            key: const Key('new-mark'),
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                          ),
                        ),
                        const SizedBox(width: Space.x2),
                      ],
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: titleStyle ?? type.heading.copyWith(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      sub!,
                      maxLines: subLines,
                      overflow: TextOverflow.ellipsis,
                      style: type.label.copyWith(
                        color: t.fgMuted,
                        fontWeight: FontWeight.w400,
                        fontFeatures: tabular,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: Space.x3), trailing!],
            if (chevron) ...[
              const SizedBox(width: Space.x1),
              Icon(Icons.chevron_right_rounded, size: 20, color: t.fgFaint),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Pressable(onTap: onTap, pressedScale: 1, semanticLabel: semanticLabel, child: row);
  }
}

/// A milestone: the day, what it is, what it beat, and by how much.
class MilestoneRow extends StatelessWidget {
  const MilestoneRow({super.key, required this.milestone, this.onTap, this.unread});

  final Milestone milestone;
  final VoidCallback? onTap;

  /// Whether it is new; as the core says when it is not given.
  final bool? unread;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final gain = milestone.gain;
    return ListRow(
      leading: DayBlock(milestone.set.at),
      title: w.milestoneTitle(milestone),
      mark: unread ?? milestone.unread,
      sub: w.milestoneSub(milestone),
      subLines: 2,
      trailing: Text(
        signedWeight(gain.value, gain.unit),
        style: context.type.numInline.copyWith(fontSize: 15, color: t.success),
      ),
      onTap: onTap,
    );
  }
}

/// An exercise in a list: when it was last done, which way it goes, and what it is now.
class LiftRow extends StatelessWidget {
  const LiftRow({super.key, required this.lift, required this.onTap});

  final LiftProgress lift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final estimate = lift.estimate;
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final change = estimate?.change30d;
    return ListRow(
      title: lift.exercise.name,
      sub: [
        if (lift.stall is StallStuck) w.stalled,
        if (lift.lastAt != null) w.dayOf(lift.lastAt!) else w.noDate,
        if (lift.sessions > 0) w.workouts(lift.sessions),
      ].join(' · '),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!narrow && lift.points.length > 1) ...[
            Sparkline(
              values: [for (final point in lift.points) point.e1rm.value],
              color: lift.stall is StallStuck ? t.warning : null,
            ),
            const SizedBox(width: Space.x3),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: 56 * MediaQuery.textScalerOf(context).scale(1)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                BigNum(
                  estimate == null ? '—' : estimateNumber(estimate.best.e1rm),
                  unit: estimate == null ? null : unitText(estimate.best.e1rm.unit),
                  size: NumSize.inline,
                  color: estimate == null
                      ? t.fgFaint
                      : estimate.recent
                      ? null
                      : t.fgMuted,
                  align: Alignment.centerRight,
                ),
                if (change != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    signedWeight(change.value, change.unit),
                    style: type.label.copyWith(
                      fontSize: 12,
                      height: 16 / 12,
                      color: change.value > 0
                          ? t.success
                          : change.value < 0
                          ? t.danger
                          : t.fgMuted,
                      fontFeatures: tabular,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// A lift that no longer gets better, or that was not done for weeks: with the reason, never
/// only the word.
class StallNote extends StatelessWidget {
  const StallNote({super.key, required this.lift, this.onTap});

  final LiftProgress lift;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final (title, reason) = switch (lift.stall) {
      StallStuck(:final best, :final since, :final sessions, :final days) => (
        w.stalledTitle(lift.exercise.name),
        w.stuckReason(
          best: estimateText(best.e1rm),
          bestDay: w.dayOf(best.set.at),
          sessions: sessions,
          days: days,
          since: estimateText(since.e1rm),
        ),
      ),
      StallAway(:final lastAt, :final days) => (
        w.awayTitle(lift.exercise.name),
        w.awayReason(days, w.dayOf(lastAt)),
      ),
      _ => ('', ''),
    };
    return FittinCard(
      key: Key('stall-${lift.exercise.id}'),
      padding: const EdgeInsets.fromLTRB(Space.x4, 14, Space.x3, 14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            lift.stall is StallStuck ? Icons.trending_flat_rounded : Icons.schedule_rounded,
            size: 22,
            color: t.warning,
          ),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.heading.copyWith(fontSize: 16)),
                const SizedBox(height: Space.x1),
                Text(reason, style: type.label.copyWith(fontWeight: FontWeight.w400)),
              ],
            ),
          ),
          if (onTap != null)
            Padding(
              padding: const EdgeInsets.only(left: Space.x1, top: 1),
              child: Icon(Icons.chevron_right_rounded, size: 20, color: t.fgFaint),
            ),
        ],
      ),
    );
  }
}

/// Quiet words under a card that explain its numbers.
class HelpText extends StatelessWidget {
  const HelpText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x3),
    child: Text(
      text,
      style: context.type.label.copyWith(
        color: context.tokens.fgMuted,
        fontWeight: FontWeight.w400,
      ),
    ),
  );
}

/// A page while it is read or when it could not be.
class PageState extends StatelessWidget {
  const PageState({super.key, required this.failed, required this.onRetry, required this.skeleton});

  final bool failed;
  final VoidCallback onRetry;
  final List<Widget> skeleton;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    if (failed) {
      return FittinCard(
        child: ErrorState(title: w.failedTitle, body: w.failedBody, onRetry: onRetry),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, part) in skeleton.indexed) ...[
          if (i > 0) const SizedBox(height: Space.cardGap),
          part,
        ],
      ],
    );
  }
}
