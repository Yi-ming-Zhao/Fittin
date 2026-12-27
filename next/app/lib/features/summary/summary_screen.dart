/// After Finish, and any workout of the past (DESIGN.md §4.4): what was done, what the
/// program does with it, and every set with its estimated max. A set is corrected by
/// tapping it, through a preview; nothing opens again.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/question_card.dart';
import '../../widgets/set_sheets.dart';
import '../../widgets/set_details.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import '../session/session_screen.dart';
import '../video/set_video_sheet.dart';
import 'correct_sheet.dart';
import 'share_sheet.dart';
import 'past_sheets.dart';
import 'summary_strings.dart';

/// [finished]: just now, after Finish. [record]: from the history.
enum SummaryMode { finished, record }

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({
    super.key,
    required this.workoutId,
    this.initial,
    this.mode = SummaryMode.finished,
  });

  final String workoutId;
  final WorkoutView? initial;
  final SummaryMode mode;

  @override
  State<SummaryScreen> createState() => SummaryScreenState();
}

class SummaryScreenState extends State<SummaryScreen> {
  WorkoutView? view;
  bool failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    view = widget.initial;
    if (view == null) _load();
  }

  Future<void> _load() async {
    if (failed) setState(() => failed = false);
    final app = context.appRead;
    final loaded = await app.attempt(() => app.core.workout(widget.workoutId));
    if (!mounted) return;
    setState(() {
      view = loaded ?? view;
      failed = loaded == null && view == null;
    });
  }

  /// One command that leads away from here: at most one at a time. [id] is given when
  /// trying again, so the core does it once.
  Future<WorkoutView?> _command(Change change, {String? id, required void Function() again}) async {
    if (_busy) return null;
    _busy = true;
    final app = context.appRead;
    final next = await app.attempt(
      () => app.core.command(workout: widget.workoutId, id: id ?? newId(), changes: [change]),
      retry: again,
    );
    _busy = false;
    return mounted ? next : null;
  }

  Future<void> _toSession(WorkoutView view) =>
      Navigator.of(context)
          .pushReplacement(summaryRoute(context, SessionScreen(workoutId: view.id, initial: view)));

  /// Takes the finish back.
  Future<void> undo({String? id}) async {
    final command = view?.undo;
    if (command == null) return;
    final made = id ?? newId();
    final app = context.appRead;
    final back = await _command(
      ChangeUndo(command: command),
      id: made,
      again: again(() => undo(id: made)),
    );
    if (back == null) return;
    app.say(app.s.t('undone'));
    await _toSession(back);
  }

  /// Opens a finished workout again; it counts again once it is finished.
  Future<void> continueIt({String? id}) async {
    final made = id ?? newId();
    final opened = await _command(
      const ChangeReopen(),
      id: made,
      again: again(() => continueIt(id: made)),
    );
    if (opened != null) await _toSession(opened);
  }

  Future<void> delete() async {
    final app = context.appRead;
    if (!await showDeleteWorkout(context, view!) || !mounted) return;
    Navigator.of(context).pop();
    app.say(app.s.su('deleted'));
    unawaited(app.refreshHome());
  }

  Future<void> move() async {
    final moved = await showWhen(context, view!);
    if (moved == null || !mounted) return;
    setState(() => view = moved);
    final app = context.appRead;
    app.say(app.s.su('whenMoved', {'day': dateText(app.s, moved.startedAt)}));
    unawaited(app.refreshHome());
  }

  Future<void> correct(EntryView entry, SetView set) async {
    final view = this.view;
    if (view == null || view.status is! StatusFinished) return;
    final app = context.appRead;
    final corrected = await showCorrect(context, view: view, entry: entry, set: set);
    if (corrected == null || !mounted) return;
    setState(() => this.view = corrected);
    app.say(app.s.t('corrected'));
    unawaited(app.refreshHome());
  }

  void _menu() {
    final s = context.appRead.s;
    showMenuSheet(
      context,
      title: workoutTitle(s, view!.title),
      lines: [
        menuLine(
          Icons.play_arrow_rounded,
          s.t('continueThis'),
          continueIt,
          sub: s.t('continueThisSub'),
        ),
        menuLine(Icons.event_rounded, s.su('when'), move, sub: s.su('whenSub')),
        menuLine(
          Icons.delete_outline_rounded,
          s.su('putAway'),
          delete,
          sub: s.su('putAwaySub'),
          danger: true,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final view = this.view;
    if (view == null) {
      return PageScaffold(
        layout: PageLayout.detail,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GlassIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: s.t('back'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(height: Space.x5),
          if (failed)
            ErrorState(title: s.su('failedTitle'), body: s.su('failedBody'), onRetry: _load)
          else
            const _SummarySkeleton(),
        ],
      );
    }
    final record = widget.mode == SummaryMode.record;
    final finished = view.status is StatusFinished;
    final day = dateText(s, view.startedAt);
    final hint = Text(
      s.t('tapToCorrect'),
      style: context.type.label.copyWith(color: context.tokens.fgMuted),
    );
    final duration = view.totals.duration;
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: record
          ? null
          : Padding(
              padding: EdgeInsets.fromLTRB(
                Space.side(MediaQuery.sizeOf(context).width),
                Space.x3,
                Space.side(MediaQuery.sizeOf(context).width),
                Space.x3 + MediaQuery.paddingOf(context).bottom,
              ),
              child: PrimaryButton(
                key: const Key('back-today'),
                height: 64,
                label: s.su('doneButton'),
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              ),
            ),
      children: [
        ScreenHeader(
          back: record,
          eyebrow: record ? day : s.su('complete'),
          title: workoutTitle(s, view.title),
          subtitle: [
            if (record) timeText(view.startedAt) else day,
            if (duration != null) durationText(s, duration),
            if (record)
              if (view.program case WorkoutProgram(:final name, :final version))
                s.su('planVersion', {'name': name, 'n': version}),
          ].join(' · '),
          trailing: [
            if (finished && view.totals.setsDone > 0)
              GlassIconButton(
                key: const Key('share'),
                icon: Icons.ios_share_rounded,
                tooltip: s.su('share'),
                onPressed: () => showShare(context, view),
              ),
            if (!record)
              GlassIconButton(
                icon: Icons.undo_rounded,
                tooltip: s.t('undo'),
                onPressed: view.undo == null ? null : undo,
              )
            else if (finished)
              GlassIconButton(
                icon: Icons.more_horiz_rounded,
                tooltip: s.t('menu'),
                onPressed: _menu,
              ),
          ],
        ),
        SummaryStats(view: view),
        if (view.records.isNotEmpty) ...[
          SectionLabel(s.su('records')),
          RecordsCard(records: view.records),
        ],
        ProgramOutcome(view: view, record: record),
        SectionLabel(s.su('exercises')),
        if (record && finished && view.entries.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: hint,
          ),
        for (final (i, entry) in view.entries.indexed) ...[
          if (i > 0) const SizedBox(height: Space.cardGap),
          _ExerciseTable(
            workout: view.id,
            entry: entry,
            best: _bestOf(entry),
            records: {for (final record in view.records) record.set},
            onSet: finished ? (set) => correct(entry, set) : null,
          ),
        ],
        if (!record && finished && view.entries.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.x3),
            child: hint,
          ),
        if (view.note.isNotEmpty) ...[
          SectionLabel(s.su('note')),
          FittinCard(child: Text(view.note, style: context.type.body)),
        ],
      ],
    );
  }

  /// The set of [entry] with the highest estimated max, when there is more than one.
  static String? _bestOf(EntryView entry) {
    SetView? best;
    for (final set in entry.sets) {
      final value = set.e1rm?.value;
      if (value != null && set.done != null && value > (best?.e1rm?.value ?? 0)) best = set;
    }
    return best?.id;
  }
}

/// "8.4" and "t", "940" and "kg", "18.5k" and "lb".
(String, String) volumeParts(Weight volume) {
  final value = volume.value;
  if (volume.unit is WeightUnitKg) {
    return value >= 1000 ? (number1(value / 1000), 't') : (number(value.roundToDouble()), 'kg');
  }
  return value >= 1000
      ? ('${number1(value / 1000)}k', 'lb')
      : (number(value.roundToDouble()), 'lb');
}

/// Volume, sets and the best estimated max, and what was left out.
class SummaryStats extends StatelessWidget {
  const SummaryStats({super.key, required this.view});

  final WorkoutView view;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final totals = view.totals;
    final best = totals.best;
    final (volume, volumeUnit) = totals.volume.value > 0 ? volumeParts(totals.volume) : ('—', '');
    final out = [
      for (final entry in view.entries)
        if (notDoneOf(entry) case final n when n > 0) '${entry.exercise.name} ($n)',
    ];
    Widget stat(String label, String value, String? unit) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(label)),
        const SizedBox(height: Space.x2),
        BigNum(value, unit: unit, color: value == '—' ? t.fgFaint : null),
      ],
    );
    final line = Container(
      width: hairline(context),
      margin: const EdgeInsets.symmetric(horizontal: Space.x4),
      color: t.divider,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          highlight: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: stat(s.su('volume'), volume, volumeUnit)),
                    line,
                    Expanded(
                      child: stat(s.su('sets'), '${totals.setsDone}', '/ ${totals.setsPlanned}'),
                    ),
                    line,
                    Expanded(
                      child: stat(
                        s.su('topE1rm'),
                        best == null ? '—' : estimateNumber(best.e1rm),
                        best == null ? null : unitText(best.e1rm.unit),
                      ),
                    ),
                  ],
                ),
              ),
              if (best != null) ...[
                const SizedBox(height: Space.x4),
                Container(height: hairline(context), color: t.divider),
                const SizedBox(height: Space.x3),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: Space.x2),
                    Expanded(
                      child: Text(
                        '${s.su('bestSet')} · ${best.exercise.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.label,
                      ),
                    ),
                    const SizedBox(width: Space.x2),
                    Text(shortDone(best.done), style: type.numInline.copyWith(fontSize: 15)),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (out.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.x3),
            child: Text(
              s.sun('leftOut', notDoneCount(view), {'list': out.join(', ')}),
              key: const Key('left-out'),
              style: type.label.copyWith(color: t.fgMuted),
            ),
          ),
      ],
    );
  }
}

/// What the lifter never did before: the set, and what it is the best of.
class RecordsCard extends StatelessWidget {
  const RecordsCard({super.key, required this.records});

  final List<NewRecord> records;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    String what(NewRecord record) => switch (record.kind) {
      RecordKindEstimatedMax(:final e1rm, :final before) => s.su('recordMax', {
        'to': estimateText(e1rm),
        'from': estimateText(before),
      }),
      RecordKindWeight(:final before) => s.su(record.done.reps == 1 ? 'recordOne' : 'recordReps', {
        'reps': record.done.reps,
        'from': weightText(before),
      }),
      _ => '',
    };
    return FittinCard(
      key: const Key('records'),
      padding: const EdgeInsets.symmetric(horizontal: Space.card, vertical: Space.x1),
      child: Column(
        children: [
          for (final (i, record) in records.indexed) ...[
            if (i > 0) Container(height: hairline(context), color: t.divider),
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.x3),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 22, color: t.success),
                    const SizedBox(width: Space.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.exercise.name,
                            style: type.body.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            what(record),
                            style: type.label.copyWith(
                              color: t.fgDim,
                              fontFeatures: type.numInline.fontFeatures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.x2),
                    Text(
                      shortDone(DoneSet(weight: record.done.weight, reps: record.done.reps)),
                      style: type.numInline,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One line of "What the program does with this".
typedef OutcomeLine = ({String name, String text, String? delta, bool up, bool down});

OutcomeLine? outcomeLine(BuildContext context, Effect effect) {
  final s = context.s;
  OutcomeLine line(String name, String text, {String? delta, int way = 0}) =>
      (name: name, text: text, delta: delta, up: way > 0, down: way < 0);
  return switch (effect) {
    EffectWorking(:final name, :final from, :final to) =>
      from == null
          ? line(name, s.su('nextTime', {'to': weightText(to)}), way: 1)
          : from.unit != to.unit
          ? line(name, s.su('nextTime', {'to': weightText(to)}))
          : sameWeight(from, to)
          ? line(name, s.su('nextSame', {'to': weightText(to)}))
          : line(
              name,
              s.su('nextTime', {'to': weightText(to)}),
              delta: signedWeight(to.value - from.value, to.unit),
              way: to.value > from.value ? 1 : -1,
            ),
    EffectStage(:final name, :final from, :final to) => line(
      name,
      s.su('stageMove', {'from': stageText(from), 'to': stageText(to)}),
    ),
    EffectMax(:final name, :final kind, :final from, :final to) =>
      from == null
          ? line(
              liftName(name),
              s.su('maxFirst', {'kind': kindText(s, kind), 'to': weightText(to)}),
              way: 1,
            )
          : line(
              liftName(name),
              s.su('maxMove', {
                'kind': kindText(s, kind),
                'from': weightText(from),
                'to': weightText(to),
              }),
              way: to.value > from.value ? 1 : -1,
            ),
    EffectWeekDone() => line(s.su('weekDone'), s.su('weekDoneSub')),
    EffectProgramDone() => line(s.su('programDone'), s.su('programDoneSub')),
    _ => null,
  };
}

/// What the program does with the workout, and what it asks.
class ProgramOutcome extends StatelessWidget {
  const ProgramOutcome({super.key, required this.view, required this.record});

  final WorkoutView view;

  /// A workout of the past: only the questions that still wait for an answer.
  final bool record;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final lines = [for (final effect in view.effects) ?outcomeLine(context, effect)];
    final open = context.app.home?.run?.proposals ?? const <ProposalView>[];
    final questions = [
      for (final effect in view.effects)
        if (effect is EffectAsked &&
            (!record || open.any((proposal) => proposal.key == effect.value.key)))
          effect.value,
    ];
    final own = view.title.isEmpty && !view.entries.any((entry) => entry.planned);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(s.t(record ? 'effectsTitle' : 'whatProgram')),
        FittinCard(
          key: const Key('effects'),
          padding: lines.isEmpty
              ? const EdgeInsets.all(Space.card)
              : const EdgeInsets.symmetric(horizontal: Space.card, vertical: Space.x1),
          child: lines.isEmpty
              ? Text(
                  s.t(own ? 'ownMovesNothing' : 'nothingChanges'),
                  style: type.body.copyWith(color: t.fgDim),
                )
              : Column(
                  children: [
                    for (final (i, line) in lines.indexed) ...[
                      if (i > 0) Container(height: hairline(context), color: t.divider),
                      _OutcomeRow(line: line),
                    ],
                  ],
                ),
        ),
        if (questions.isNotEmpty) ...[
          SectionLabel(s.su('questions')),
          for (final (i, question) in questions.indexed) ...[
            if (i > 0) const SizedBox(height: Space.cardGap),
            QuestionCard(key: ValueKey(question.key), proposal: question),
          ],
        ],
      ],
    );
  }
}

class _OutcomeRow extends StatelessWidget {
  const _OutcomeRow({required this.line});

  final OutcomeLine line;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final ink = line.up
        ? t.success
        : line.down
        ? t.warning
        : t.fgMuted;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.x3),
        child: Row(
          children: [
            Icon(
              line.up
                  ? Icons.arrow_upward_rounded
                  : line.down
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_forward_rounded,
              size: 20,
              color: ink,
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name, style: type.body.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 1),
                  Text(
                    line.text,
                    style: type.label.copyWith(
                      color: t.fgDim,
                      fontFeatures: type.numInline.fontFeatures,
                    ),
                  ),
                ],
              ),
            ),
            if (line.delta != null) ...[
              const SizedBox(width: Space.x2),
              Text(line.delta!, style: type.numInline.copyWith(color: ink)),
            ],
          ],
        ),
      ),
    );
  }
}

/// The sets of an exercise: # | weight × reps | RPE | e1RM.
class _ExerciseTable extends StatelessWidget {
  const _ExerciseTable({
    required this.workout,
    required this.entry,
    required this.best,
    required this.records,
    required this.onSet,
  });

  final String workout;
  final EntryView entry;
  final String? best;

  /// The sets that are a record of some kind.
  final Set<String> records;
  final void Function(SetView set)? onSet;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final head = type.eyebrow.copyWith(letterSpacing: type.zh ? 0 : 0.4);
    final weighted = entry.sets.any((set) => set.e1rm != null);
    return FittinCard(
      padding: const EdgeInsets.fromLTRB(0, Space.card, 0, Space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.card),
            child: Row(
              children: [
                Expanded(child: Text(entry.exercise.name, style: type.heading)),
                if (entry.skipped)
                  Text(s.t('skippedTag'), style: type.label.copyWith(color: t.setSkipped)),
              ],
            ),
          ),
          for (final line in [
            if (entry.swappedFrom != null) s.t('swappedFrom', {'name': entry.swappedFrom!.name}),
            if (entry.note.isNotEmpty) entry.note,
          ])
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.card, 2, Space.card, 0),
              child: Text(line, style: type.label.copyWith(color: t.fgMuted)),
            ),
          if (entry.sets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.card, Space.x3, Space.card, 2),
              child: _Cells(
                set: Text(s.su('colSet'), style: head),
                done: Text(s.su('colDone'), style: head),
                rpe: Text(s.su('colRpe'), style: head),
                e1rm: Text(weighted ? s.su('colE1rm') : '', style: head),
              ),
            ),
          for (final set in entry.sets)
            _SetLine(
              workout: workout,
              entry: entry,
              set: set,
              label: set.role is RoleWarmup
                  ? s.ss('warmShort', {'i': placeOf(entry, set).$1})
                  : '${placeOf(entry, set).$1}',
              best: set.id == best,
              record: records.contains(set.id),
              onTap: onSet == null ? null : () => onSet!(set),
            ),
        ],
      ),
    );
  }
}

class _Cells extends StatelessWidget {
  const _Cells({required this.set, required this.done, required this.rpe, required this.e1rm});

  final Widget set, done, rpe, e1rm;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 34, child: set),
        Expanded(flex: 10, child: done),
        Expanded(
          flex: 4,
          child: Align(alignment: Alignment.centerRight, child: rpe),
        ),
        Expanded(
          flex: 6,
          child: Align(alignment: Alignment.centerRight, child: e1rm),
        ),
      ],
    );
  }
}

class _SetLine extends StatelessWidget {
  const _SetLine({
    required this.workout,
    required this.entry,
    required this.set,
    required this.label,
    required this.best,
    required this.record,
    required this.onTap,
  });

  final String workout;
  final EntryView entry;
  final SetView set;
  final String label;
  final bool best;
  final bool record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final done = set.done;
    final warm = set.role is RoleWarmup;
    final ink = done == null || warm ? t.fgMuted : t.fg;
    final num = type.numInline.copyWith(fontSize: 16, color: ink);
    final timed = isTimed(set);
    final String what;
    if (done == null) {
      what = shortAim(s, entry, set);
    } else if (timed) {
      what = '${done.reps} s${done.weight == null ? '' : ' × ${number(done.weight!.value)}'}';
    } else if (done.weight == null) {
      what = '${s.su('bw')} × ${done.reps}';
    } else {
      what = '${number(done.weight!.value)} × ${done.reps}';
    }
    final least = minReps(set.planned?.reps);
    return Pressable(
      key: Key('set-${set.id}'),
      onTap: onTap,
      pressedScale: 1,
      haptic: Haptic.selection,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.card),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cells(
                set: Text(label, style: num.copyWith(fontSize: 14, color: t.fgMuted)),
                done: Row(
                  children: [
                    Flexible(
                      child: Text(
                        what,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: done == null
                            ? num.copyWith(
                                decoration: TextDecoration.lineThrough,
                                decorationColor: t.setSkipped,
                                decorationThickness: 1.5,
                              )
                            : num,
                      ),
                    ),
                    if (record) ...[
                      const SizedBox(width: Space.x2),
                      Icon(
                        Icons.emoji_events_outlined,
                        size: 16,
                        color: t.success,
                        semanticLabel: s.su('recordTag'),
                      ),
                    ] else if (best) ...[
                      const SizedBox(width: Space.x2),
                      Semantics(
                        label: s.su('bestSet'),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                        ),
                      ),
                    ],
                    if (missed(set)) ...[
                      const SizedBox(width: Space.x2),
                      Text('/ $least', style: type.label.copyWith(color: t.danger)),
                    ],
                  ],
                ),
                rpe: Text(
                  done?.rpe == null ? (done == null || warm ? '' : '–') : number(done!.rpe!),
                  style: num.copyWith(color: done?.rpe == null ? t.fgFaint : t.fgDim),
                ),
                e1rm: done == null
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.t('leftOut'),
                          style: type.label.copyWith(color: t.setSkipped),
                        ),
                      )
                    : Text(
                        set.e1rm == null ? '' : estimateNumber(set.e1rm!),
                        style: num.copyWith(color: best ? t.accent : t.fgDim),
                      ),
              ),
              for (final more in [
                ?_target(s, set),
                for (final drop in set.drops) '↳ ${dropText(drop)}',
                if (observedText(s, set.observed) case final seen when seen.isNotEmpty) seen,
              ])
                Padding(
                  padding: const EdgeInsets.only(left: 34, bottom: 6),
                  child: Text(
                    more,
                    style: type.label.copyWith(
                      color: t.fgDim,
                      fontFeatures: type.numInline.fontFeatures,
                    ),
                  ),
                ),
              if (set.note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 34, bottom: 6),
                  child: Text(set.note, style: type.label.copyWith(color: t.fgMuted)),
                ),
              if (done != null)
                Padding(
                  padding: const EdgeInsets.only(left: 34),
                  child: SetVideoLine(
                    workout: workout,
                    set: set.id,
                    title: '${entry.exercise.name} · ${setLabel(s, entry, set)}',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the plan asked for, where another weight or other reps were done.
String? _target(Strings s, SetView set) {
  final planned = set.planned, done = set.done;
  if (planned == null || done == null) return null;
  final weight = switch (planned.target) {
    TargetLoad(:final value) => value.weight,
    _ => null,
  };
  final asked = minReps(planned.reps);
  final same =
      (weight == null || (done.weight != null && sameWeight(weight, done.weight!))) &&
      (planned.reps is RepsFixed && asked == done.reps) &&
      (planned.rpe == null || planned.rpe == done.rpe);
  if (same) return null;
  final reps = repsText(s, planned.reps);
  return s.su('planned', {
    'what': [
      weight == null ? reps : '${number(weight.value)} × $reps',
      if (planned.rpe != null) '@${number(planned.rpe!)}',
    ].join(' '),
  });
}

class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton(width: 120, height: 10),
        SizedBox(height: Space.x3),
        Skeleton(width: 220, height: 30),
        SizedBox(height: Space.x6),
        Skeleton(height: 96, radius: Radii.card),
        SizedBox(height: Space.section),
        Skeleton(height: 140, radius: Radii.card),
        SizedBox(height: Space.section),
        Skeleton(height: 240, radius: Radii.card),
      ],
    );
  }
}
