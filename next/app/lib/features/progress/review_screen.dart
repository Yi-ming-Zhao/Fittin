/// The lifter's own review: some days next to the days before them, how heavy the sets were
/// against a measured max, and the sets that went another way than planned.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_sheets.dart' show showWeightPad;
import 'progress_widgets.dart';
import 'reads.dart';
import 'review_sets.dart';
import 'review_strings.dart';

enum _Part { compare, intensity, queue }

/// The longest review of the core.
const _mostDays = 366;

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> with Reads<PeriodReview, ReviewScreen> {
  _Part _part = _Part.compare;

  /// Days back from today, or null for days the lifter picked.
  int? _back = 28;
  late DateTimeRange _days = _until(28);
  ReviewedExercise? _exercise;
  String? _setup;
  Weight? _max;
  double _atLeast = 80;

  static DateTimeRange _until(int days) {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day - days + 1),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  static Date _date(DateTime day) => Date(year: day.year, month: day.month, day: day.day);

  Date get _first => _date(_days.start);
  Date get _last => _date(_days.end);

  ReviewedOnly? get _only =>
      _exercise == null ? null : ReviewedOnly(exercise: _exercise!.exercise.id, setup: _setup);

  @override
  Future<PeriodReview> ask(Core core) => core.reviewPeriod(_first, _last, _only);

  void _ask(VoidCallback change) {
    setState(change);
    read();
  }

  Future<void> _pickDays() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: _days,
    );
    if (picked == null || !mounted) return;
    final earliest = DateTime(picked.end.year, picked.end.month, picked.end.day - _mostDays + 1);
    _ask(() {
      _back = null;
      _days = picked.start.isBefore(earliest)
          ? DateTimeRange(start: earliest, end: picked.end)
          : picked;
    });
  }

  Future<void> _pickExercise() async {
    final r = ReviewStrings(context.appRead.s);
    final picked = await showFittinSheet<(ReviewedExercise?,)>(
      context,
      title: r.exercise,
      builder: (sheet) => SingleChildScrollView(
        child: RowsCard(
          inset: Space.x4,
          children: [
            // The intensity is that of one exercise.
            if (_part == _Part.compare)
              ListRow(
                key: const Key('review-all'),
                title: r.all,
                onTap: () => Navigator.of(sheet).pop((null,)),
              ),
            for (final one in answer?.exercises ?? const <ReviewedExercise>[])
              ListRow(
                key: Key('review-${one.exercise.id}'),
                title: one.exercise.name,
                onTap: () => Navigator.of(sheet).pop((one,)),
              ),
            if (answer?.exercises.isEmpty ?? true) ListRow(title: r.noExercises),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _ask(() {
      // A max is that of one lift.
      if (picked.$1?.exercise.id != _exercise?.exercise.id) _max = null;
      _exercise = picked.$1;
      _setup = null;
    });
  }

  Future<void> _pickMax() async {
    final app = context.appRead;
    final typed = await showWeightPad(
      context,
      title: ReviewStrings(app.s).max,
      eyebrow: _exercise!.exercise.name,
      message: ReviewStrings(app.s).maxNote,
      value: _max?.value,
      unit: unitText(_max?.unit ?? app.settings!.unit),
    );
    if (typed == null || typed.value <= 0 || !mounted) return;
    setState(
      () => _max = Weight(
        value: typed.value,
        unit: typed.unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = ReviewStrings(context.s);
    return PageScaffold(
      key: const Key('review-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: context.w.training, title: r.title, bottom: Space.x4),
        FittinSegmented<_Part>(
          value: _part,
          options: [
            (_Part.compare, r.compare),
            (_Part.intensity, r.intensity),
            (_Part.queue, r.queue),
          ],
          onChanged: (part) => setState(() => _part = part),
        ),
        const SizedBox(height: Space.x3),
        if (_part == _Part.queue)
          const _Queue()
        else ...[
          ..._choices(r),
          const SizedBox(height: Space.cardGap),
          if (answer == null)
            PageState(
              failed: failed,
              onRetry: read,
              skeleton: const [Skeleton(height: 320, radius: Radii.card)],
            )
          else if (_part == _Part.compare)
            _Compare(review: answer!)
          else if (_only == null || _max == null)
            EmptyState(icon: Icons.speed_rounded, title: r.intensity, body: r.intensityStart)
          else
            _Intensity(
              first: _first,
              last: _last,
              only: _only!,
              max: _max!,
              atLeast: _atLeast,
              onAtLeast: (share) => setState(() => _atLeast = share),
            ),
        ],
      ],
    );
  }

  List<Widget> _choices(ReviewStrings r) {
    final setups = _exercise?.setups ?? const <String>[];
    return [
      Wrap(
        spacing: Space.x2,
        children: [
          for (final (days, name) in [(7, r.week1), (28, r.weeks4), (84, r.weeks12)])
            FittinChip(
              key: Key('review-days-$days'),
              label: name,
              selected: _back == days,
              onTap: () => _ask(() {
                _back = days;
                _days = _until(days);
              }),
            ),
          FittinChip(
            key: const Key('review-days-other'),
            label: _back == null ? context.w.span(_first, _last) : r.otherDays,
            selected: _back == null,
            onTap: _pickDays,
          ),
        ],
      ),
      const SizedBox(height: Space.x2),
      RowGroup(
        children: [
          SettingsRow(
            key: const Key('review-exercise'),
            label: r.exercise,
            value: _exercise?.exercise.name ?? (_part == _Part.compare ? r.all : r.choose),
            onTap: _pickExercise,
          ),
          if (_part == _Part.intensity && _exercise != null)
            SettingsRow(
              key: const Key('review-max'),
              label: r.max,
              value: _max == null ? r.enterMax : weightText(_max!),
              onTap: _pickMax,
            ),
        ],
      ),
      // One nameless setup is no choice.
      if (setups.length > 1) ...[
        const SizedBox(height: Space.x3),
        Eyebrow(r.setup),
        Wrap(
          spacing: Space.x2,
          children: [
            for (final setup in [null, ...setups])
              FittinChip(
                label: setup == null ? r.anySetup : r.setupName(setup),
                selected: _setup == setup,
                onTap: () => _ask(() => _setup = setup),
              ),
          ],
        ),
      ],
    ];
  }
}

// ---- Compare ----

class _Compare extends StatelessWidget {
  const _Compare({required this.review});

  final PeriodReview review;

  @override
  Widget build(BuildContext context) {
    final r = ReviewStrings(context.s);
    final now = review.now, before = review.before;
    final type = context.type;
    Widget head(String name, PeriodWork work) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Eyebrow(name),
          Text(
            context.w.span(work.first, work.last),
            textAlign: TextAlign.right,
            style: type.label.copyWith(
              color: context.tokens.fgMuted,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
    Widget row(
      String key,
      String label,
      String Function(PeriodWork work) value, [
      bool Function(ReviewedSet set)? of,
    ]) => _CompareRow(
      name: key,
      label: label,
      now: value(now),
      before: value(before),
      onNow: () => _open(context, label, now, of),
      onBefore: () => _open(context, label, before, of),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x2, Space.x2),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: Space.x2, bottom: Space.x2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(child: SizedBox()),
                    head(r.now, now),
                    head(r.before, before),
                  ],
                ),
              ),
              row('workouts', r.workouts, (work) => '${work.workouts}'),
              row('sets', r.workSets, (work) => '${work.workSets}'),
              row('hard', r.hardSets, (work) => '${work.hardSets}', (set) => set.hard),
              row(
                'rated',
                r.rated,
                (work) => r.ratedOf(work.ratedSets, work.workSets),
                (set) => set.rated,
              ),
              row('volume', r.volume, (work) => volumeText(work.volume)),
            ],
          ),
        ),
        HelpText(r.compareHelp),
      ],
    );
  }

  void _open(
    BuildContext context,
    String label,
    PeriodWork work,
    bool Function(ReviewedSet set)? of,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReviewSetsPage(
        title: label,
        eyebrow: context.w.span(work.first, work.last),
        sets: [
          for (final set in work.sets)
            if (of == null || of(set)) set,
        ],
      ),
    ),
  );
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.name,
    required this.label,
    required this.now,
    required this.before,
    required this.onNow,
    required this.onBefore,
  });

  final String name, label, now, before;
  final VoidCallback onNow, onBefore;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    Widget cell(String side, String text, Color ink, VoidCallback onTap) => Expanded(
      child: Pressable(
        key: Key('review-$name-$side'),
        onTap: onTap,
        semanticLabel: '$label: $text',
        child: Container(
          constraints: const BoxConstraints(minHeight: Targets.min),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: Space.x2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, style: type.numInline.copyWith(fontSize: 17, color: ink)),
          ),
        ),
      ),
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: type.label)),
        cell('now', now, t.fg, onNow),
        cell('before', before, t.fgMuted, onBefore),
      ],
    );
  }
}

// ---- Intensity ----

class _Intensity extends StatefulWidget {
  const _Intensity({
    required this.first,
    required this.last,
    required this.only,
    required this.max,
    required this.atLeast,
    required this.onAtLeast,
  });

  final Date first, last;
  final ReviewedOnly only;
  final Weight max;
  final double atLeast;
  final ValueChanged<double> onAtLeast;

  @override
  State<_Intensity> createState() => _IntensityState();
}

class _IntensityState extends State<_Intensity> with Reads<IntensityReview, _Intensity> {
  @override
  Future<IntensityReview> ask(Core core) =>
      core.relativeIntensity(widget.first, widget.last, widget.only, widget.max, widget.atLeast);

  @override
  void didUpdateWidget(_Intensity old) {
    super.didUpdateWidget(old);
    if (old.first != widget.first ||
        old.last != widget.last ||
        old.only != widget.only ||
        old.max != widget.max ||
        old.atLeast != widget.atLeast) {
      read();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ReviewStrings(context.s);
    final t = context.tokens;
    final review = answer;
    if (review == null) {
      return PageState(
        failed: failed,
        onRetry: read,
        skeleton: const [Skeleton(height: 200, radius: Radii.card)],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Eyebrow(r.atLeast),
        Wrap(
          spacing: Space.x2,
          children: [
            for (final share in const [70.0, 80.0, 85.0, 90.0, 95.0])
              FittinChip(
                key: Key('at-least-${number(share)}'),
                label: '${number(share)}%',
                number: true,
                selected: widget.atLeast == share,
                onTap: () => widget.onAtLeast(share),
              ),
          ],
        ),
        const SizedBox(height: Space.x2),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  key: const Key('heavy-reps'),
                  label: r.repsFrom(number(widget.atLeast)),
                  value: '${review.reps}',
                ),
              ),
              const SizedBox(width: Space.cardGap),
              Expanded(
                child: StatCard(
                  key: const Key('inol'),
                  label: r.inol,
                  value: review.inol == null ? '—' : review.inol!.toStringAsFixed(2),
                ),
              ),
            ],
          ),
        ),
        HelpText(r.intensityHelp),
        const SizedBox(height: Space.x4),
        if (review.sets.isEmpty)
          Text(r.noSets, style: context.type.label.copyWith(color: t.fgMuted))
        else
          RowsCard(
            inset: Space.x4 + DayBlock.widthOf(context) + Space.x3,
            children: [
              for (final one in review.sets)
                ListRow(
                  key: Key('intensity-${one.set.set.workout}-${one.set.set.set}'),
                  leading: DayBlock(one.set.set.at),
                  title: context.w.done(one.set.set.done, timed: one.set.timed),
                  titleStyle: context.type.numInline.copyWith(fontSize: 16),
                  sub: [
                    r.setNumber(one.set.number),
                    ...r.observed(one.set.observed),
                    if (one.leftOut != null) r.leftOut(one.leftOut!),
                  ].join(' · '),
                  subLines: 3,
                  trailing: one.percent == null
                      ? null
                      : BigNum(
                          number1(one.percent!),
                          unit: '%',
                          size: NumSize.inline,
                          color: one.heavy ? t.accent : null,
                        ),
                  onTap: () => openWorkout(context, one.set.set.workout),
                ),
            ],
          ),
      ],
    );
  }
}

// ---- The queue ----

class _Queue extends StatefulWidget {
  const _Queue();

  @override
  State<_Queue> createState() => _QueueState();
}

class _QueueState extends State<_Queue> with Reads<ReviewQueue, _Queue> {
  QueueFilter _show = const QueueFilterAll();
  bool _marking = false;

  @override
  Future<ReviewQueue> ask(Core core) => core.reviewQueue(_show);

  /// Without [keys] all that the filter has.
  Future<void> _mark(List<String>? keys) async {
    if (_marking) return;
    _marking = true;
    final app = context.appRead;
    final left = await app.attempt(() => app.core.markReviewed(keys, _show));
    _marking = false;
    if (left != null && mounted) setState(() => answer = left);
  }

  Future<void> _markAll(int n) async {
    final r = ReviewStrings(context.appRead.s);
    final yes = await showFittinDialog<bool>(
      context,
      title: r.markAllAsk,
      body: r.markAllBody(n),
      actions: [DialogAction(r.keep, false), DialogAction(r.markAll(n), true)],
    );
    if (yes == true && mounted) await _mark(null);
  }

  @override
  Widget build(BuildContext context) {
    final r = ReviewStrings(context.s);
    final t = context.tokens;
    final queue = answer;
    if (queue == null) {
      return PageState(
        failed: failed,
        onRetry: read,
        skeleton: const [
          SkeletonCard(leading: true, lines: [0.5, 0.8]),
          SkeletonCard(leading: true, lines: [0.5, 0.8]),
        ],
      );
    }
    final counts = [
      (const QueueFilterAll(), queue.all),
      (const QueueFilterDeviations(), queue.deviations),
      (const QueueFilterNotes(), queue.notes),
    ];
    final here = counts.firstWhere((one) => one.$1 == _show).$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.x2,
          children: [
            for (final (QueueFilter show, n) in counts)
              FittinChip(
                key: Key('queue-${show.runtimeType}'),
                label: r.filter(show, n),
                selected: _show == show,
                onTap: () {
                  setState(() => _show = show);
                  read();
                },
              ),
          ],
        ),
        const SizedBox(height: Space.x2),
        if (queue.sets.isEmpty)
          EmptyState(icon: Icons.check_rounded, title: r.queueEmpty, body: r.queueHelp)
        else ...[
          RowsCard(
            inset: Space.x4 + DayBlock.widthOf(context) + Space.x3,
            children: [
              for (final set in queue.sets)
                Row(
                  key: Key('queue-${set.key}'),
                  children: [
                    Expanded(
                      child: ListRow(
                        leading: DayBlock(set.at),
                        title: set.exercise.name,
                        // What was done, what was planned, and what the lifter wrote.
                        sub: [
                          '${r.setNumber(set.number)} · '
                              '${set.done == null ? r.notDone : context.w.done(set.done!, timed: set.timed).replaceAll(' ', '\u00a0')}',
                          if (set.planned != null) r.planned(set.planned!),
                          if (r.observed(set.observed) case final seen when seen.isNotEmpty)
                            seen.join(' · '),
                          if (set.note.isNotEmpty) '“${set.note}”',
                        ].join('\n'),
                        subLines: 6,
                        onTap: () => openWorkout(context, set.workout),
                      ),
                    ),
                    Pressable(
                      key: Key('mark-${set.key}'),
                      semanticLabel: r.mark,
                      onTap: () => _mark([set.key]),
                      child: SizedBox(
                        width: 56,
                        height: 64,
                        child: Icon(Icons.check_circle_outline_rounded, color: t.accent),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (here > queue.sets.length) HelpText(r.newest(queue.sets.length, here)),
          const SizedBox(height: Space.x4),
          SecondaryButton(
            key: const Key('mark-all'),
            label: r.markAll(here),
            onPressed: () => _markAll(here),
          ),
          HelpText(r.queueHelp),
        ],
      ],
    );
  }
}
