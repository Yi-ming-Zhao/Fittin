/// Starting a plan: every max on one sheet, typed one after the other on keys that stay in
/// place, then the first weights of week 1 to look over and to change, then Start.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_sheets.dart' show showWeightPad;
import 'plan_words.dart';
import 'plans_api.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';

/// What is entered so far; kept while the lifter goes from the review back to the maxes.
class _Entry {
  _Entry(this.max) : text = max.max == null ? '' : number(max.max!.value), unit = max.max?.unit;

  /// The one-rep max of a lift the plan takes a five-rep max of.
  _Entry.one(this.max) : text = '';

  final MaxView max;
  final row = GlobalKey();
  String text;

  /// The unit of what is typed; the lifter's own for a new number.
  WeightUnit? unit;

  Weight? weight(WeightUnit own) {
    final value = double.tryParse(text);
    return value == null || value <= 0 ? null : Weight(value: value, unit: unit ?? own);
  }
}

Future<void> startPlan(BuildContext context, ProgramView program) async {
  // Made once: Start pressed twice, or tried again, starts one run.
  final runId = newId();
  final (:needed, :optional) = splitMaxes(program);
  if (needed.isEmpty && optional.isEmpty) return _review(context, program, runId, const []);
  final s = context.appRead.s;
  final kinds = {for (final max in needed) max.kind};
  await showFittinSheet<void>(
    context,
    eyebrow: program.program.name,
    title: s.ps(switch (kinds.length == 1 ? kinds.first : null) {
      MaxKindTrainingMax() => 'maxesTitleTm',
      MaxKindOneRepMax() => 'maxesTitleOne',
      _ => 'maxes',
    }),
    builder: (context) => _MaxesSheet(
      program: program,
      runId: runId,
      needed: [for (final max in needed) _Entry(max)],
      optional: [for (final max in optional) _Entry(max)],
    ),
  );
}

Future<void> _review(
  BuildContext context,
  ProgramView program,
  String runId,
  List<LiftMax> maxes,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => StartReviewScreen(program: program, runId: runId, maxes: maxes),
  ),
);

class _MaxesSheet extends StatefulWidget {
  const _MaxesSheet({
    required this.program,
    required this.runId,
    required this.needed,
    required this.optional,
  });

  final ProgramView program;
  final String runId;
  final List<_Entry> needed;
  final List<_Entry> optional;

  @override
  State<_MaxesSheet> createState() => _MaxesSheetState();
}

class _MaxesSheetState extends State<_MaxesSheet> {
  late bool _all = widget.needed.isEmpty;
  int _at = 0;

  /// The first key replaces what the row shows, as on every number pad of the app.
  bool _fresh = true;

  /// The plan takes five-rep maxes. Many lifters know their one-rep max better: the core
  /// works out the other from it.
  late final bool _five =
      widget.needed.isNotEmpty &&
      widget.needed.every((entry) => entry.max.kind is MaxKindFiveRepMax);
  late final List<_Entry> _ones = [for (final entry in widget.needed) _Entry.one(entry.max)];
  bool _one = false;

  List<_Entry> get _needed => _one ? _ones : widget.needed;
  List<_Entry> get _rows => [..._needed, if (_all) ...widget.optional];
  bool get _last => _at >= _rows.length - 1;

  void _go(int at) {
    setState(() {
      _at = at;
      _fresh = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final row = _rows[_at].row.currentContext;
      if (row == null) return;
      Scrollable.ensureVisible(
        row,
        alignment: 0.5,
        duration: Motion.of(context, Motion.small),
        curve: Motion.enter,
      );
    });
  }

  void _type(String key) {
    setState(() {
      final entry = _rows[_at];
      entry.text = NumberKeys.type(entry.text, key, fresh: _fresh);
      entry.unit = context.appRead.unit;
      _fresh = false;
    });
  }

  void _unknown() {
    setState(() => _rows[_at].text = '');
    if (!_last) _go(_at + 1);
  }

  Future<void> _next() async {
    if (!_last) return _go(_at + 1);
    final app = context.appRead;
    final own = app.unit;
    final maxes = await app.attempt(
      () async => [
        for (final entry in [..._needed, ...widget.optional])
          if (entry.weight(own) case final weight?)
            LiftMax(
              lift: entry.max.lift,
              max: _one && _ones.contains(entry) ? await app.core.fiveRepMax(weight) : weight,
            ),
      ],
      retry: again(_next),
    );
    if (maxes == null || !mounted) return;
    await _review(context, widget.program, widget.runId, maxes);
  }

  /// One line of help: what the main lifts take of these maxes, or what the kind means.
  String _help(Strings s) {
    if (_one) return s.ps('maxesHelpOne');
    final shares = {
      for (final track in widget.program.tracks)
        if (track.start case TrackStartOfMax(:final share)) share,
    };
    if (shares.isNotEmpty) {
      final top = shares.reduce((a, b) => a > b ? a : b);
      return s.ps('maxesHelpShare', {'pct': planPercent(top)});
    }
    return kindHelp(s, (widget.needed.firstOrNull ?? widget.optional.first).max.kind);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_five) ...[
          FittinSegmented<bool>(
            key: const Key('max-kind'),
            value: _one,
            options: [(false, s.ps('kFiveRm').trim()), (true, s.ps('kOneRm').trim())],
            onChanged: (one) => setState(() {
              _one = one;
              _at = 0;
              _fresh = true;
            }),
          ),
          const SizedBox(height: Space.x3),
        ],
        Text(_help(s), style: context.type.label.copyWith(color: t.fgDim)),
        const SizedBox(height: Space.x3),
        Flexible(
          child: SingleChildScrollView(
            key: const Key('max-rows'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, entry) in _rows.indexed)
                  KeyedSubtree(
                    key: entry.row,
                    child: _MaxRow(
                      entry: entry,
                      active: i == _at,
                      onTap: () => _go(i),
                      onUnknown: _unknown,
                    ),
                  ),
                if (!_all && widget.optional.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextAction(
                      key: const Key('max-optional'),
                      icon: Icons.add_rounded,
                      label: s.pn('addOptional', widget.optional.length),
                      onPressed: () {
                        _all = true;
                        _go(widget.needed.length);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.x1),
        NumberKeys(
          onKey: _type,
          actionKey: const Key('max-next'),
          action: s.ps(_last ? 'reviewLoads' : 'nextMax'),
          actionIcon: _last ? Icons.checklist_rounded : Icons.arrow_downward_rounded,
          onAction: _next,
        ),
      ],
    );
  }
}

class _MaxRow extends StatelessWidget {
  const _MaxRow({
    required this.entry,
    required this.active,
    required this.onTap,
    required this.onUnknown,
  });

  final _Entry entry;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onUnknown;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final empty = entry.text.isEmpty;
    final name = liftName(entry.max.name);
    final unit = unitText(entry.unit ?? app.unit);
    return Pressable(
      key: Key('max-${entry.max.lift}'),
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      selected: active,
      semanticLabel: '$name, ${empty ? s.ps('maxUnknown') : '${entry.text} $unit'}',
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        padding: const EdgeInsets.symmetric(horizontal: Space.x3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.inner),
          border: Border.all(color: active ? t.accent : t.accent.withValues(alpha: 0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  name,
                  style: context.type.heading.copyWith(color: active ? t.fg : t.fgDim),
                ),
              ),
            ),
            if (active && empty)
              TextAction(
                key: const Key('max-unknown'),
                label: s.ps('dontKnow'),
                onPressed: onUnknown,
              ),
            const SizedBox(width: Space.x2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: ExcludeSemantics(
                child: BigNum(
                  empty ? '—' : entry.text,
                  unit: empty ? null : unit,
                  color: empty ? t.fgFaint : null,
                  align: Alignment.centerRight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The first work sets of week 1 with where each weight comes from, before anything is
/// saved. Going back returns to the maxes as they were typed.
class StartReviewScreen extends StatefulWidget {
  const StartReviewScreen({
    super.key,
    required this.program,
    required this.runId,
    required this.maxes,
  });

  final ProgramView program;
  final String runId;
  final List<LiftMax> maxes;

  @override
  State<StartReviewScreen> createState() => _StartReviewScreenState();
}

class _StartReviewScreenState extends State<StartReviewScreen> {
  List<PlannedDay>? _days;

  /// What the plan and the lifter's own training say, by track.
  Map<String, FirstWeight> _first = const {};

  /// What the lifter changed here, by track.
  final _own = <String, Weight>{};
  Failure? _failure;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    if (_failure != null) setState(() => _failure = null);
    final loaded = await app.attempt(() async {
      final id = widget.program.program.id;
      try {
        if (_first.isEmpty) {
          _first = {
            for (final first in await app.core.startReview(id, widget.maxes, const []))
              first.track: first,
          };
        }
        return (await app.core.startPreview(id, widget.maxes, weights: _weights), null);
      } on CoreFailed catch (error) {
        return (null, error.failure);
      }
    });
    if (loaded == null || !mounted) return;
    setState(() {
      _days = loaded.$1 ?? _days;
      _failure = loaded.$2;
    });
  }

  /// The weights the plan does not know itself: those entered here, and those from the
  /// lifter's own sets, which Start agrees to.
  List<TrackWeight> get _weights => [
    for (final first in _first.values)
      if (_own[first.track] ?? (first.source is FirstWeightSourceSuggested ? first.weight : null)
          case final weight?)
        TrackWeight(track: first.track, weight: weight),
  ];

  /// Asks for the first weight of a track. The weight it had is one tap away.
  Future<void> _change(FirstWeight first, String name) async {
    final app = context.appRead;
    final s = app.s;
    final before = first.weight;
    final now = _own[first.track] ?? before;
    final unit = now?.unit ?? app.unit;
    final typed = await showWeightPad(
      context,
      title: s.ps('firstWeightOf'),
      eyebrow: name,
      value: now?.value,
      unit: unitText(unit),
      quick: [
        if (before != null && before.unit == unit)
          (
            s.ps(first.source is FirstWeightSourceSuggested ? 'quickSuggested' : 'quickPlan', {
              'w': number(before.value),
            }),
            before.value,
          ),
      ],
    );
    if (typed == null || !mounted) return;
    final weight = Weight(
      value: typed.value,
      unit: typed.unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg(),
    );
    if (weight.value <= 0 || (before != null && sameWeight(weight, before))) {
      _own.remove(first.track);
    } else {
      _own[first.track] = weight;
    }
    await _load();
  }

  SlotView? _planned(int day, int slot) => widget.program.blocks.first.weeks.first.days
      .elementAtOrNull(day)
      ?.slots
      .elementAtOrNull(slot);

  /// The line under the title: what these weights are, and once for all rows what a dash is.
  String _subtitle(Strings s, RunView? running) {
    var rows = 0, chosen = 0, missing = 0;
    for (final (i, day) in (_days ?? const <PlannedDay>[]).indexed) {
      for (final (j, slot) in day.slots.indexed) {
        final first = slot.sets.where((set) => set.role is RoleWork).firstOrNull;
        if (first == null) continue;
        rows++;
        if (first.rpe != null || targetWeight(first.target) != null) continue;
        chosen++;
        final plan = _planned(i, j);
        if (plan != null && missingMax(s, widget.program, plan, widget.maxes) != null) missing++;
      }
    }
    final all = rows > 0 && chosen == rows && missing == 0;
    return [
      if (running != null)
        s.ps(widget.program.program.active ? 'reviewSubRestart' : 'reviewSubSwitch', {
          'name': running.program,
        })
      else if (!all)
        s.ps('reviewSub'),
      if (_first.values.any((first) => first.source is FirstWeightSourceSuggested))
        s.ps('reviewSuggested'),
      if (chosen > 0) s.ps(all ? 'reviewAll' : 'reviewSome'),
    ].join('\n');
  }

  Future<void> _start() async {
    if (_starting) return;
    setState(() => _starting = true);
    final app = context.appRead;
    final home = await app.attempt(
      () => app.core.startRun(
        id: widget.runId,
        program: widget.program.program.id,
        maxes: widget.maxes,
        weights: _weights,
      ),
      retry: again(_start),
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (home == null) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.showHome(home);
    app.openTab('today');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final type = context.type;
    final days = _days;
    final failure = _failure;
    final running = app.home?.run;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: Padding(
        padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x4),
        child: PrimaryButton(
          key: const Key('review-start'),
          label: s.ps('startPlan'),
          loading: _starting,
          onPressed: days == null ? null : _start,
        ),
      ),
      children: [
        ScreenHeader(
          back: true,
          eyebrow: widget.program.program.name,
          title: s.ps('reviewTitle'),
          subtitle: _subtitle(s, running),
          bottom: Space.x4,
        ),
        if (failure != null)
          FittinCard(
            child: ErrorState(
              title: s.ps('errReview'),
              body: failureText(s, failure),
              onRetry: _load,
            ),
          )
        else if (days == null)
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: Space.cardGap),
            const SkeletonCard(lines: [0.4, 0.9, 0.8, 0.85], height: 220),
          ]
        else
          for (final (i, day) in days.indexed) ...[
            if (i > 0) const SizedBox(height: Space.cardGap),
            FittinCard(
              key: Key('review-day-${i + 1}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(s.ps('dayN', {'n': i + 1}), style: type.numberAt(22, color: t.fgDim)),
                      const SizedBox(width: Space.x3),
                      Expanded(child: Text(day.name, style: type.heading)),
                    ],
                  ),
                  const SizedBox(height: Space.x3),
                  const PlanDivider(),
                  for (final (j, slot) in day.slots.indexed)
                    _LoadRow(
                      key: Key('review-${i + 1}-${j + 1}'),
                      program: widget.program,
                      slot: slot,
                      plan: _planned(i, j),
                      maxes: widget.maxes,
                      first: _first[_planned(i, j)?.track],
                      own: _own.containsKey(_planned(i, j)?.track),
                      onChange: _change,
                    ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

class _LoadRow extends StatelessWidget {
  const _LoadRow({
    super.key,
    required this.program,
    required this.slot,
    required this.plan,
    required this.maxes,
    required this.first,
    required this.own,
    required this.onChange,
  });

  final ProgramView program;

  /// The same slot on the plan's page.
  final SlotView? plan;

  final PlannedSlot slot;

  /// What the lifter entered.
  final List<LiftMax> maxes;

  /// The first weight of its track; null when the weight is a share of a max, which is
  /// changed on the page before.
  final FirstWeight? first;

  /// The lifter entered the weight here.
  final bool own;

  final void Function(FirstWeight first, String name) onChange;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final work = [...slot.sets.where((set) => set.role is RoleWork)];
    if (work.isEmpty) return const SizedBox.shrink();
    final weight = targetWeight(work.first.target);
    final plan = this.plan;
    final first = this.first;
    final source = own
        ? s.ps('srcOwn')
        : (first == null ? null : firstWeightText(s, first)) ??
              sourceText(s, program, plan, work.first) ??
              (plan == null ? null : missingMax(s, program, plan, maxes));
    final name = slot.exercise.name;
    final value = weight == null
        ? Text('—', style: type.numInline.copyWith(color: t.fgFaint))
        : BigNum(number(weight.value), unit: unitText(weight.unit), size: NumSize.inline);
    // A weight that is nobody's to enter: the lifter's own, a band, a time.
    final fixed = switch (first?.source) {
      null => true,
      FirstWeightSourceUnknown(:final why) => why is NoSuggestionNoWeight,
      _ => false,
    };
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: type.body.copyWith(fontWeight: FontWeight.w500)),
                Text(
                  [plannedSets(s, work), ?source].join(' · '),
                  style: type.label.copyWith(color: t.fgMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.x3),
          if (fixed)
            Padding(
              padding: const EdgeInsets.only(right: Space.x3),
              child: value,
            )
          else
            Container(
              constraints: const BoxConstraints(minHeight: 40, minWidth: 72),
              padding: const EdgeInsets.symmetric(horizontal: Space.x3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.inner),
                border: Border.all(
                  color: own ? t.accent : t.border,
                  width: own ? 1 : hairline(context),
                ),
              ),
              child: value,
            ),
        ],
      ),
    );
    final said = [
      name,
      plannedSets(s, work),
      ?source,
      weight == null ? s.ps('srcChoose') : weightText(weight),
    ].join(', ');
    if (fixed) return Semantics(label: said, excludeSemantics: true, child: row);
    return Pressable(
      onTap: () => onChange(first!, name),
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      semanticLabel: said,
      excludeChildSemantics: true,
      child: row,
    );
  }
}
