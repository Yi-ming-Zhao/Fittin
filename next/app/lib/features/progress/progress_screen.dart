/// The PR tab (DESIGN.md §4.6): what the lifter can do now, how it got there, what was new,
/// and the ways to the training behind it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../history/history_screen.dart';
import 'calendar_screen.dart';
import 'estimate_sheet.dart';
import 'lift_chart.dart';
import 'lift_screen.dart';
import 'lifts_screen.dart';
import 'milestones_screen.dart';
import 'muscles_screen.dart';
import 'progress_widgets.dart';
import 'reads.dart';
import 'review_screen.dart';
import 'review_strings.dart';
import 'volume_screen.dart';

/// How many of the other exercises stand on this page.
const _others = 5;

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> with Reads<Progress, ProgressScreen> {
  /// The heaviest singles instead of the estimates.
  bool _lifted = false;

  /// The lift whose line is shown.
  int _chosen = 0;

  @override
  Future<Progress> ask(Core core) => core.progress();

  /// Opens a page and reads this one again after it: something may have changed there.
  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await read();
  }

  void _lift(ExerciseName exercise) => _go(LiftScreen(exercise: exercise));

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final page = answer;
    return PageScaffold(
      // Without a workout there is one card, and one column.
      wide: page == null || page.overview.workouts > 0,
      children: [
        ScreenHeader(
          eyebrow: w.eyebrow,
          title: w.title,
          bottom: Space.x4,
          trailing: [
            GlassIconButton(
              key: const Key('open-calendar'),
              icon: Icons.calendar_month_rounded,
              tooltip: w.calendar,
              onPressed: () => _go(const CalendarScreen()),
            ),
          ],
        ),
        if (page == null)
          OneColumn(
            child: PageState(failed: failed, onRetry: read, skeleton: const [_Loading()]),
          )
        else if (page.overview.workouts == 0)
          FittinCard(
            child: EmptyState(
              icon: Icons.trending_up_rounded,
              title: w.emptyTitle,
              body: w.emptyBody,
              action: w.toToday,
              onAction: () => context.appRead.openTab('today'),
            ),
          )
        else
          _page(page),
      ],
    );
  }

  Widget _page(Progress page) {
    final w = context.w;
    final main = page.lifts.take(3).toList();
    final others = [...page.lifts.skip(3), ...page.others];
    final chosen = _chosen.clamp(0, main.length - 1);
    final total = _lifted ? page.liftedTotal : page.estimatedTotal;
    final stalled = [
      for (final lift in page.lifts)
        if (lift.stall != null) lift,
    ];
    return TwoColumns(
      left: [
        FittinSegmented<bool>(
          value: _lifted,
          options: [(false, w.estimated), (true, w.lifted)],
          onChanged: (lifted) => setState(() => _lifted = lifted),
        ),
        if (total != null) _TotalLine(total: total, lifted: _lifted),
        const SizedBox(height: Space.x4),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, lift) in main.indexed) ...[
                if (i > 0) const SizedBox(width: Space.x2),
                Expanded(
                  child: _LiftCard(
                    key: Key('lift-${lift.exercise.id}'),
                    lift: lift,
                    lifted: _lifted,
                    selected: i == chosen,
                    onTap: () => setState(() => _chosen = i),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.cardGap),
        _ChartCard(
          lift: main[chosen],
          lifted: _lifted,
          page: chosen,
          pages: main.length,
          onPage: (page) => setState(() => _chosen = page),
          onDetails: () => _lift(main[chosen].exercise),
        ),
        for (final lift in stalled) ...[
          const SizedBox(height: Space.cardGap),
          StallNote(lift: lift, onTap: lift.sessions == 0 ? null : () => _lift(lift.exercise)),
        ],
      ],
      right: [
        SectionLabel(
          top: TwoColumns.above(context, Space.section),
          page.unread == 0 ? w.milestones : '${w.milestones} · ${w.unread(page.unread)}',
          link: page.milestones.isEmpty ? null : w.viewAll,
          onLink: () => _go(const MilestonesScreen()),
        ),
        if (page.milestones.isEmpty)
          Text(w.noMilestones, style: context.type.label.copyWith(color: context.tokens.fgMuted))
        else
          RowsCard(
            inset: Space.x4 + DayBlock.widthOf(context) + Space.x3,
            children: [
              for (final milestone in page.milestones)
                MilestoneRow(milestone: milestone, onTap: () => _lift(milestone.exercise)),
            ],
          ),
        if (others.isNotEmpty) ...[
          SectionLabel(
            w.otherLifts,
            link: w.allLifts(
              page.lifts.where((lift) => lift.sessions > 0).length + page.others.length,
            ),
            onLink: () => _go(const LiftsScreen()),
          ),
          RowsCard(
            inset: Space.x4,
            children: [
              for (final lift in others.take(_others))
                LiftRow(
                  key: Key('other-${lift.exercise.id}'),
                  lift: lift,
                  onTap: () => _lift(lift.exercise),
                ),
            ],
          ),
        ],
        SectionLabel(w.training),
        _TrainingLinks(overview: page.overview, onOpen: _go),
      ],
    );
  }
}

/// The three lifts together: the number of the page.
class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.total, required this.lifted});

  final Total total;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final change = total.change30d;
    return Padding(
      padding: const EdgeInsets.only(top: Space.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(lifted ? w.totalLifted : w.totalEstimated),
          const SizedBox(height: Space.x1),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: Space.x4,
            children: [
              BigNum(
                number(total.total.value),
                unit: unitText(total.total.unit),
                size: NumSize.hero,
                semanticsLabel: weightText(total.total),
              ),
              if (change != null)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: ChangeIn30(change)),
            ],
          ),
        ],
      ),
    );
  }
}

/// One of the three: its name, its number and how it changed. A tap shows its line.
class _LiftCard extends StatelessWidget {
  const _LiftCard({
    super.key,
    required this.lift,
    required this.lifted,
    required this.selected,
    required this.onTap,
  });

  final LiftProgress lift;
  final bool lifted, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final estimate = lift.estimate, single = lift.single;
    final weight = lifted ? single?.done.weight : estimate?.best.e1rm;
    final quiet = type.label.copyWith(
      fontSize: 12,
      height: 16 / 12,
      color: t.fgMuted,
      fontWeight: FontWeight.w400,
    );
    final Widget below;
    if (weight == null) {
      below = Text(lifted ? w.noSingle : w.noEstimate, maxLines: 2, style: quiet);
    } else if (lifted) {
      below = Text(w.dayOf(single!.at), maxLines: 1, style: quiet);
    } else if (!estimate!.recent) {
      below = Text(w.asOf(w.dayOf(estimate.best.set.at)), maxLines: 2, style: quiet);
    } else if (estimate.change30d case final change?) {
      below = ChangeIn30(change, over: false);
    } else {
      below = Text(w.workouts(estimate.sessions), maxLines: 1, style: quiet);
    }
    // The hairline of a card is close to the accent in some palettes, so the chosen lift is
    // drawn like a chosen segment: tinted, with its name in the accent.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? t.accentDim : null,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: FittinCard(
        selected: selected,
        padding: const EdgeInsets.fromLTRB(Space.x3, 14, Space.x2, 14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Eyebrow(w.shortName(lift.exercise), color: selected ? t.accent : null),
            ),
            const SizedBox(height: Space.x2),
            SizedBox(
              height: 32 * MediaQuery.textScalerOf(context).scale(1),
              child: BigNum(
                weight == null
                    ? '—'
                    : lifted
                    ? number(weight.value)
                    : estimateNumber(weight),
                unit: weight == null ? null : unitText(weight.unit),
                color: weight == null ? t.fgFaint : null,
              ),
            ),
            const SizedBox(height: 6),
            below,
          ],
        ),
      ),
    );
  }
}

/// The line of the chosen lift. A swipe shows the next lift.
class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.lift,
    required this.lifted,
    required this.page,
    required this.pages,
    required this.onPage,
    required this.onDetails,
  });

  final LiftProgress lift;
  final bool lifted;
  final int page, pages;
  final ValueChanged<int> onPage;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final shown = lifted ? lift.singles.length : lift.points.length;
    final best = lift.estimate?.best;
    return GestureDetector(
      onHorizontalDragEnd: (drag) {
        final v = drag.primaryVelocity ?? 0;
        if (v.abs() > 80) onPage((page + (v < 0 ? 1 : -1)) % pages);
      },
      child: FittinCard(
        key: const Key('chart-card'),
        padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x4, Space.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lift.exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.heading,
                      ),
                      if (shown > 0)
                        Text(
                          lifted ? w.singlesOf(shown) : w.lastWorkouts(shown),
                          style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                        ),
                    ],
                  ),
                ),
                if (lift.sessions > 0)
                  Transform.translate(
                    offset: const Offset(Space.x3, 0),
                    child: TextAction(
                      key: const Key('lift-details'),
                      label: w.detailsShort,
                      onPressed: onDetails,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.x2),
            LiftChart(
              key: ValueKey((lift.exercise.id, lifted)),
              lift: lift,
              lifted: lifted,
              height: 190,
              scrub: false,
            ),
            if (!lifted && best != null)
              _Source(
                text: w.from(w.done(best.set.done), w.dayOf(best.set.at)),
                onTap: () => showEstimate(context, lift),
              ),
            if (pages > 1) ...[
              const SizedBox(height: Space.x2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages; i++)
                    AnimatedContainer(
                      duration: Motion.of(context, Motion.small),
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: i == page ? 14 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == page ? t.accent : t.border,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "From 150 × 3 @9 on 23 Dec ⓘ": opens where the number comes from.
class _Source extends StatelessWidget {
  const _Source({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      key: const Key('estimate-source'),
      onTap: onTap,
      pressedScale: 1,
      borderRadius: BorderRadius.circular(Radii.inner),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min),
        child: Row(
          children: [
            Flexible(
              child: Text(
                text,
                style: context.type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.info_outline_rounded, size: 16, color: t.fgMuted),
          ],
        ),
      ),
    );
  }
}

/// The ways to the work behind the numbers, each with what it would say first.
class _TrainingLinks extends StatelessWidget {
  const _TrainingLinks({required this.overview, required this.onOpen});

  final Overview overview;
  final ValueChanged<Widget> onOpen;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final top = overview.topMuscle;
    return RowGroup(
      children: [
        SettingsRow(
          key: const Key('open-volume'),
          icon: Icons.bar_chart_rounded,
          label: w.volume,
          sub: overview.workoutsWeek == 0
              ? w.volumeNone
              : w.volumeSub(overview.hardSetsWeek, volumeText(overview.volumeWeek)),
          onTap: () => onOpen(const VolumeScreen()),
        ),
        SettingsRow(
          key: const Key('open-muscles'),
          icon: Icons.accessibility_new_rounded,
          label: w.muscles,
          sub: top == null
              ? w.musclesNone
              : w.musclesSub(w.muscle(top.muscle), w.setsHalf(top.sets)),
          onTap: () => onOpen(const MusclesScreen()),
        ),
        SettingsRow(
          key: const Key('open-days'),
          icon: Icons.calendar_month_rounded,
          label: w.calendar,
          sub: w.calendarSub(overview.trainedDays30d),
          onTap: () => onOpen(const CalendarScreen()),
        ),
        SettingsRow(
          key: const Key('open-review'),
          icon: Icons.fact_check_outlined,
          label: ReviewStrings(w.s).title,
          sub: ReviewStrings(w.s).sub,
          onTap: () => onOpen(const ReviewScreen()),
        ),
        SettingsRow(
          key: const Key('open-log'),
          icon: Icons.menu_book_rounded,
          label: w.log,
          sub: w.workouts(overview.workouts),
          onTap: () => onOpen(const HistoryScreen()),
        ),
      ],
    );
  }
}

/// The page while it is read: the same blocks at the same places.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Skeleton(height: 40, radius: Radii.pill),
      SizedBox(height: Space.x6),
      Skeleton(width: 150, height: 11),
      SizedBox(height: Space.x3),
      Skeleton(width: 210, height: 52),
      SizedBox(height: Space.x5),
      Row(
        children: [
          Expanded(child: Skeleton(height: 104, radius: Radii.card)),
          SizedBox(width: Space.x2),
          Expanded(child: Skeleton(height: 104, radius: Radii.card)),
          SizedBox(width: Space.x2),
          Expanded(child: Skeleton(height: 104, radius: Radii.card)),
        ],
      ),
      SizedBox(height: Space.cardGap),
      Skeleton(height: 320, radius: Radii.card),
    ],
  );
}
