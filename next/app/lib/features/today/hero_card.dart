/// The hero of Today (1.6 `today_workout_hero_card`, with the day's work in it): the next
/// session, the workout that is open, a program that is over, or no plan at all.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../session/why_sheet.dart';
import 'prescription.dart';
import 'today_strings.dart';

/// Rows of the day's work shown before "+ 2 more".
const heroRows = 5;

/// On a short phone fewer, so that the button is still on the screen.
int heroRowsOf(BuildContext context) => MediaQuery.sizeOf(context).height < 720 ? 3 : heroRows;

/// The shared frame: a highlighted card with the accent glow, eyebrow and title.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.eyebrow,
    this.shortEyebrow,
    required this.title,
    this.live = false,
    this.subtitle,
    this.action,
    required this.children,
  });

  final String eyebrow;

  /// Where [eyebrow] does not fit beside the button.
  final String? shortEyebrow;
  final String title;

  /// A workout is open: the pulsing dot, the eyebrow in the accent.
  final bool live;
  final String? subtitle;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The button's 48 px sit in the card's padding, so the eyebrow stays on top.
          SizedBox(
            height: action == null ? null : 32,
            child: Row(
              children: [
                if (live) ...[const PulsingDot(), const SizedBox(width: Space.x2)],
                Expanded(
                  child: FirstFit(
                    children: [
                      Eyebrow(eyebrow, color: live ? t.accent : null, maxLines: 2),
                      if (shortEyebrow != null) Eyebrow(shortEyebrow!, maxLines: 2),
                    ],
                  ),
                ),
                if (action != null) ...[
                  // Clear of the button, whose circle is wider than its box.
                  const SizedBox(width: Space.x3),
                  SizedBox(
                    width: 40,
                    child: OverflowBox(
                      maxWidth: Targets.min,
                      maxHeight: Targets.min,
                      child: action,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.x2),
          Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type.title.copyWith(fontSize: 30, height: 34 / 30),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: Space.x1),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.label.copyWith(color: t.fgDim),
            ),
          ],
          ...children,
        ],
      ),
    );
  }
}

/// The next (or chosen) day of the program.
class SessionHero extends StatelessWidget {
  const SessionHero({
    super.key,
    required this.run,
    required this.card,
    required this.day,
    required this.onStart,
    required this.onChoose,
    required this.onDetail,
    required this.onMax,
    this.onRetry,
  });

  final RunView run;
  final DayCard card;

  /// Null while the core works out the weights.
  final PlannedDay? day;
  final VoidCallback onStart;
  final VoidCallback onChoose;

  /// The whole day with every set.
  final VoidCallback onDetail;

  /// A weight waits for a max.
  final VoidCallback onMax;

  /// Set when the weights could not be read.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = TodayStrings(s);
    final t = context.tokens;
    final type = context.type;
    final number = w.day(card.day + 1);
    final own = card.name.isNotEmpty && card.name != number;
    final slots = day?.slots;
    final rows = heroRowsOf(context);
    final shown = slots == null
        ? 0
        : slots.length > rows + 1
        ? rows
        : slots.length;
    final count = slots?.length ?? card.exercises.length;
    final when = [
      if (card.done)
        w.doneThisWeek
      else if (card.day == run.nextDay)
        w.nextSession
      else
        w.chosenSession,
      w.week(run.week + 1),
    ].join(' · ');
    return _Hero(
      eyebrow: own ? '$when · $number' : when,
      // The strip below says the day too.
      shortEyebrow: when,
      title: own ? card.name : number,
      subtitle: run.program,
      action: GlassIconButton(
        key: const Key('choose-day'),
        icon: Icons.calendar_month_rounded,
        tooltip: w.chooseDay,
        onPressed: onChoose,
      ),
      children: [
        const SizedBox(height: Space.x4),
        WeekStrip(days: run.days, shown: card.day),
        const SizedBox(height: Space.x3),
        if (slots == null)
          for (final (i, exercise)
              in card.exercises.take(card.exercises.length > rows + 1 ? rows : rows + 1).indexed)
            _WaitingRow(first: i == 0, name: exercise, failed: onRetry != null)
        else ...[
          for (var i = 0; i < shown; i++)
            _WorkRow(first: i == 0, slot: slots[i], onTap: onDetail, onMax: onMax),
          if (shown < slots.length)
            Pressable(
              key: const Key('more-exercises'),
              onTap: onDetail,
              borderRadius: BorderRadius.circular(Radii.inner),
              child: SizedBox(
                height: Targets.min,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    w.more(slots.length - shown),
                    style: type.label.copyWith(color: t.fgDim),
                  ),
                ),
              ),
            ),
        ],
        if (onRetry != null)
          _Ledger(
            first: false,
            child: Row(
              children: [
                Expanded(
                  child: Text(w.dayFailed, style: type.label.copyWith(color: t.fgDim)),
                ),
                const SizedBox(width: Space.x3),
                TextAction(
                  key: const Key('day-retry'),
                  label: s.t('retry'),
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        const SizedBox(height: Space.x4),
        Text(
          [w.about(day?.minutes ?? card.minutes), w.exercises(count)].join(' · '),
          style: type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
        ),
        const SizedBox(height: Space.x3),
        if (card.done)
          SecondaryButton(key: const Key('start-day'), label: w.startAgain, onPressed: onStart)
        else
          PrimaryButton(
            key: const Key('start-day'),
            label: w.start,
            icon: Icons.play_arrow_rounded,
            onPressed: onStart,
          ),
      ],
    );
  }
}

/// One exercise of the day: name and scheme left, the weight right. The row opens the
/// whole day; the weight opens why it is what it is.
class _WorkRow extends StatelessWidget {
  const _WorkRow({
    required this.first,
    required this.slot,
    required this.onTap,
    required this.onMax,
  });

  final bool first;
  final PlannedSlot slot;
  final VoidCallback onTap;
  final VoidCallback onMax;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = TodayStrings(s);
    final t = context.tokens;
    final type = context.type;
    final plan = Prescription.of(s, slot);
    final set = plan.set;
    final target = set?.target;
    final quiet = type.label.copyWith(color: t.fgMuted);
    final Widget weight = switch (target) {
      TargetLoad(:final value) => Pressable(
        key: const Key('why-link'),
        onTap: () =>
            showWhy(context, exercise: slot.exercise.name, setLabel: plan.scheme, planned: set),
        borderRadius: BorderRadius.circular(Radii.inner),
        semanticLabel: '${weightText(value.weight)}, ${w.whyWeight}',
        excludeChildSemantics: true,
        child: _WeightBox(
          child: BigNum(
            number(value.weight.value),
            unit: unitText(value.weight.unit),
            size: NumSize.inline,
          ),
        ),
      ),
      TargetMissing(what: MissingMax()) => Pressable(
        key: const Key('enter-max'),
        onTap: onMax,
        borderRadius: BorderRadius.circular(Radii.inner),
        child: _WeightBox(
          child: Text(w.enterMax, style: quiet.copyWith(color: t.accent)),
        ),
      ),
      TargetMissing(what: MissingTopSet()) => _WeightBox(child: Text(w.fromTopSet, style: quiet)),
      _ => _WeightBox(child: Text(s.t('yourChoice'), style: quiet)),
    };
    return _Ledger(
      first: first,
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              onTap: onTap,
              borderRadius: BorderRadius.circular(Radii.inner),
              child: _NameAndScheme(
                name: slot.exercise.name,
                schemes: [if (plan.scheme.isNotEmpty) plan.scheme],
              ),
            ),
          ),
          weight,
        ],
      ),
    );
  }
}

class _NameAndScheme extends StatelessWidget {
  const _NameAndScheme({required this.name, required this.schemes});

  final String name;

  /// The line under the name: the first of these that fits is shown.
  final List<String> schemes;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.heading.copyWith(fontSize: 16, height: 21 / 16),
          ),
          if (schemes.isNotEmpty)
            FirstFit(
              children: [
                for (final scheme in schemes)
                  Text(
                    scheme,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A 48 px high touch area around a weight at the right edge.
class _WeightBox extends StatelessWidget {
  const _WeightBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: Targets.min, minWidth: Targets.min),
    padding: const EdgeInsets.only(left: Space.x3),
    child: Align(widthFactor: 1, heightFactor: 1, alignment: Alignment.centerRight, child: child),
  );
}

/// A row of the ledger, with a hairline above all but the first.
class _Ledger extends StatelessWidget {
  const _Ledger({required this.first, required this.child});

  final bool first;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: first
          ? null
          : Border(
              top: BorderSide(color: context.tokens.borderSubtle, width: hairline(context)),
            ),
    ),
    child: child,
  );
}

/// A row whose weight is still worked out: the name is known already.
class _WaitingRow extends StatelessWidget {
  const _WaitingRow({required this.first, required this.name, required this.failed});

  final bool first;
  final String name;
  final bool failed;

  @override
  Widget build(BuildContext context) => _Ledger(
    first: first,
    child: Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 54,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.heading.copyWith(fontSize: 16, height: 21 / 16),
                ),
                if (!failed) ...[const SizedBox(height: 4), const Skeleton(width: 48, height: 10)],
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.x3),
        if (failed)
          Text('—', style: context.type.numInline.copyWith(color: context.tokens.fgFaint))
        else
          const Skeleton(width: 58, height: 16),
      ],
    ),
  );
}

/// The days of the week as segments: done in the accent, the one shown taller and
/// outlined in it, the others quiet; "Day 2 of 4" on the right.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days, required this.shown});

  final List<DayCard> days;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final w = TodayStrings(context.s);
    final t = context.tokens;
    final label = w.dayOf(shown + 1, days.length);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: Space.x1),
                  Expanded(
                    child: Container(
                      height: days[i].day == shown ? 6 : 3,
                      decoration: BoxDecoration(
                        color: days[i].done
                            ? t.accent
                            : days[i].day == shown
                            ? t.accent.withValues(alpha: 0.28)
                            : t.border,
                        border: days[i].day == shown && !days[i].done
                            ? Border.all(color: t.accent, width: 1)
                            : null,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Space.x3),
          Text(
            label,
            style: context.type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
          ),
        ],
      ),
    );
  }
}

/// A workout that is open: where it stands, and one button to go on.
class ResumeHero extends StatelessWidget {
  const ResumeHero({
    super.key,
    required this.card,
    this.sets,
    required this.program,
    required this.onResume,
  });

  final WorkoutCard card;

  /// The workout with its sets; the best sets of [card] stand in until it is read.
  final WorkoutView? sets;
  final String? program;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = TodayStrings(s);
    final t = context.tokens;
    final type = context.type;
    final done = card.totals.setsDone, all = card.totals.setsPlanned;
    final long = DateTime.now().millisecondsSinceEpoch - card.startedAt > 12 * 3600e3;
    final rows = heroRowsOf(context);
    final lines = card.lines.take(card.lines.length > rows + 1 ? rows : rows + 1);
    return _Hero(
      live: true,
      eyebrow: [
        w.inProgress,
        w.startedAt(long ? shortDateText(s, at(card.startedAt)) : timeText(card.startedAt)),
      ].join(' · '),
      title: card.title.isEmpty ? w.freeTraining : card.title,
      subtitle: card.title.isEmpty ? null : program,
      children: [
        if (all > 0) ...[
          const SizedBox(height: Space.x4),
          ProgressStrip(value: done / all, semanticsLabel: w.resumeSets(done, all)),
        ],
        const SizedBox(height: Space.x3),
        for (final (i, line) in lines.indexed)
          _Ledger(
            first: i == 0,
            child: Row(
              children: [
                Expanded(
                  child: _NameAndScheme(name: line.name, schemes: _done(s, i, line)),
                ),
                const SizedBox(width: Space.x3),
                if (line.sets > 0 && line.setsDone >= line.sets)
                  Icon(Icons.check_rounded, size: 20, color: t.accent)
                else
                  Text(
                    '${line.setsDone} / ${line.sets}',
                    style: type.numInline.copyWith(color: line.setsDone == 0 ? t.fgMuted : t.fg),
                  ),
              ],
            ),
          ),
        if (lines.length < card.lines.length)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x3),
            child: Text(
              w.more(card.lines.length - lines.length),
              style: type.label.copyWith(color: t.fgDim),
            ),
          ),
        const SizedBox(height: Space.x4),
        PrimaryButton(
          key: const Key('continue-workout'),
          label: all > 0 ? w.resumeSets(done, all) : w.resume,
          icon: Icons.play_arrow_rounded,
          onPressed: onResume,
        ),
      ],
    );
  }

  /// What was done of exercise [i]: "97.5 × 3, 3, 3, 4", every weight when they fit, else
  /// the last one. A line never breaks inside a set.
  List<String> _done(Strings s, int i, CardLine line) {
    // The core's lines leave out skipped exercises.
    final entry = sets?.entries.where((entry) => !entry.skipped).elementAtOrNull(i);
    final done = [
      if (entry != null && entry.exercise.name == line.name)
        for (final set in entry.sets)
          if (set.done != null && set.role is! RoleWarmup) set.done!,
    ];
    final texts = done.isNotEmpty
        ? shortSets(s, done)
        : [if (line.best != null) shortSet(s, line.best!)];
    if (texts.isEmpty) return const [];
    return [texts.join(' · '), if (texts.length > 1) texts.last];
  }
}

/// No plan is running, or the one that ran is over (1.6's "Choose a training plan").
class ChooseHero extends StatelessWidget {
  const ChooseHero({
    super.key,
    this.finished,
    required this.onBrowse,
    required this.onFree,
    required this.onCardio,
  });

  /// The name of the program that is over.
  final String? finished;
  final VoidCallback onBrowse;
  final VoidCallback onFree;
  final VoidCallback onCardio;

  @override
  Widget build(BuildContext context) {
    final w = TodayStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final over = finished != null;
    return _Hero(
      eyebrow: over ? w.programDone : w.noPlan,
      title: over ? finished! : w.noPlanTitle,
      children: [
        const SizedBox(height: Space.x3),
        Text(over ? w.programDoneBody : w.noPlanBody, style: type.body.copyWith(color: t.fgDim)),
        const SizedBox(height: Space.x6),
        PrimaryButton(
          key: const Key('browse-plans'),
          label: w.browse,
          icon: Icons.layers_rounded,
          onPressed: onBrowse,
        ),
        const SizedBox(height: Space.x2),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextAction(
              key: const Key('free-training'),
              label: w.freeTraining,
              icon: Icons.fitness_center_rounded,
              onPressed: onFree,
            ),
            TextAction(label: w.cardio, icon: Icons.directions_run_rounded, onPressed: onCardio),
          ],
        ),
      ],
    );
  }
}

/// A small accent dot that pulses twice when it appears, then stays still, so an open
/// workout does not keep the screen repainting. Still from the start without animations.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key});

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
    value: 1,
  );

  bool _greeted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.off(context)) {
      _pulse.value = 1;
    } else if (!_greeted) {
      _pulse.forward(from: 0);
    }
    _greeted = true;
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.accent;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          // Bright at both ends, dim twice in between.
          final x = (math.cos(_pulse.value * 4 * math.pi) + 1) / 2;
          return Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.45 + 0.55 * x),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.45 * x), blurRadius: 8, spreadRadius: 1),
              ],
            ),
          );
        },
      ),
    );
  }
}
