/// A day of the plan: its exercises in order as cards, or all of it as text.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/ids.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../pick_exercises_screen.dart';
import '../plan_table_screen.dart';
import '../plan_table_strings.dart';
import '../plans_strings.dart';
import 'choice_card.dart';
import 'editor_api.dart';
import 'editor_frame.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'exercise_page.dart';
import 'plan_draft.dart';
import 'plan_editor.dart';
import 'plan_text.dart';
import 'slot_changes.dart';

class DayPage extends StatefulWidget {
  const DayPage({super.key, required this.editor, required this.at, required this.onProblem});

  final PlanEditor editor;
  final DayAt at;

  /// Goes to the place of a problem.
  final ValueChanged<PlanProblem> onProblem;

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  final _code = CodeText();
  bool _text = false;

  PlanEditor get _editor => widget.editor;
  DayAt get _at => widget.at;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _open(SlotAt at) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ExercisePage(editor: _editor, at: at, onProblem: widget.onProblem),
    ),
  );

  Future<void> _add() async {
    final s = _editor.s;
    final day = _editor.draft!.day(_at)!;
    final chosen = await pickExercises(
      context,
      title: s.es('addExercise'),
      eyebrow: dayName(s, day, _at.day),
    );
    if (chosen.isEmpty || !mounted) return;
    _editor.change((draft) => draft.withSlots(_at, (slots) => [...slots, ...chosen.map(newSlot)]));
    // One exercise is for its sets; several stay in sight.
    if (chosen.length == 1) await _open(_at.slot(day.slots.length));
  }

  void _slotOptions(SlotAt at) {
    final s = _editor.s;
    final draft = _editor.draft!;
    final slot = draft.slot(at)!;
    showRows(
      context,
      title: slot.name.text,
      rows: [
        RowOf(
          Icons.swap_horiz_rounded,
          s.es('replace'),
          () => replaceExercise(context, _editor, at),
          key: const Key('slot-replace'),
          more: true,
        ),
        RowOf(
          Icons.control_point_duplicate_rounded,
          s.es('duplicate'),
          () => _editor.change((draft) => copySlot(draft, at)),
          key: const Key('slot-copy'),
        ),
        if (at.slot > 0)
          RowOf(Icons.arrow_upward_rounded, s.es('moveUp'), () => _move(at.slot, at.slot - 1)),
        if (at.slot < draft.day(_at)!.slots.length - 1)
          RowOf(Icons.arrow_downward_rounded, s.es('moveDown'), () => _move(at.slot, at.slot + 1)),
        RowOf(
          Icons.delete_outline_rounded,
          s.es('delete'),
          () => _editor.change(
            (draft) => draft.withSlots(_at, (slots) => without(slots, at.slot)).tidied(),
            undo: s.es('deleted', {'name': slot.name.text}),
          ),
          key: const Key('slot-delete'),
          danger: true,
        ),
      ],
    );
  }

  void _move(int from, int to) =>
      _editor.change((draft) => draft.withSlots(_at, (slots) => moved(slots, from, to)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _editor,
    builder: (context, _) {
      final draft = _editor.draft;
      final day = draft?.day(_at);
      // Undone while the page was open: the day is not there any more.
      if (draft == null || day == null) return const PlaceIsGone();
      return _page(context, draft, day);
    },
  );

  Widget _page(BuildContext context, PlanDraft draft, DayForm day) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final here = [..._editor.shownProblems.where((one) => one.day == _at)];
    final minutes = day.minutes ?? _minutes(draft);
    final slots = day.slots;
    return EditorPage(
      editor: _editor,
      crumbs: [
        Crumb(s.es('plan'), () => _up(context), icon: Icons.layers_outlined),
        Crumb(runText(s, draft, _at.run), () => _up(context)),
      ],
      menu: () => showDayOptions(context, _editor, _at, onGone: () => _up(context)),
      slivers: [
        inPage(
          NameField(
            key: const Key('day-name'),
            text: day.name.text,
            hint: s.es('dayN', {'n': _at.day + 1}),
            onChanged: (text) => _editor.change(
              (draft) =>
                  draft.withDay(_at, (day) => day.copyWith(name: day.name.copyWith(text: text))),
            ),
          ),
        ),
        inPage(
          Padding(
            padding: const EdgeInsets.only(top: Space.x1, bottom: Space.x4),
            child: Text(
              [
                s.pn('exCount', slots.length),
                if (minutes != null && slots.isNotEmpty) s.ps('minutes', {'n': minutes}),
              ].join(' · '),
              style: type.label.copyWith(color: t.fgMuted),
            ),
          ),
        ),
        inPage(
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x4),
            child: FittinSegmented<bool>(
              key: const Key('day-as'),
              value: _text,
              options: [(false, s.es('asList')), (true, s.es('asText'))],
              onChanged: (text) => setState(() => _text = text),
            ),
          ),
        ),
        if (_text)
          inPage(
            PlanText<DayForm>(
              controller: _code,
              value: day,
              write: _editor.app.core.dayText,
              read: (text) => _editor.app.core.readDay(text, day),
              hint: s.es('dayTextHint'),
              onRead: (day) => _editor.change((draft) => withDayRead(draft, _at, day)),
              says: (day) => [
                s.pn('exCount', day.slots.length),
                s.en(
                  'nSets',
                  countSets(day.slots.expand((slot) => draft.groupsOf(slot)).where(isWork)),
                ),
              ].join(' · '),
              day: true,
            ),
          )
        else ...[
          if (slots.isEmpty)
            inPage(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.x4),
                child: EmptyState(
                  icon: Icons.fitness_center_rounded,
                  title: s.es('dayNoneTitle'),
                  body: s.es('dayNoneBody'),
                ),
              ),
            ),
          DragList(
            count: slots.length,
            itemKey: (i) => ValueKey('slot-$i-${slots[i].exercise}'),
            onMove: _move,
            builder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: Space.cardGap),
              child: _SlotCard(
                number: i + 1,
                draft: draft,
                slot: slots[i],
                problem: here.where((one) => one.slot == _at.slot(i)).firstOrNull,
                onTap: () => _open(_at.slot(i)),
                grip: CardGrip(
                  key: Key('slot-grip-${i + 1}'),
                  index: i,
                  label: slots[i].name.text,
                  onTap: () => _slotOptions(_at.slot(i)),
                ),
              ),
            ),
          ),
          inPage(AddCard(key: const Key('add-exercise'), label: s.es('addExercise'), onTap: _add)),
        ],
      ],
      dock: _text ? TextKeys(controller: _code) : null,
    );
  }

  /// How long the core says the day takes.
  int? _minutes(PlanDraft draft) => _editor.view?.blocks
      .elementAtOrNull(_at.run.block)
      ?.weeks
      .elementAtOrNull(draft.weekInBlock(_at.run))
      ?.days
      .elementAtOrNull(_at.day)
      ?.minutes;

  static void _up(BuildContext context) => Navigator.of(context).pop();
}

/// A new exercise of a day: three sets of eight, with a weight the lifter chooses.
SlotForm newSlot(ExerciseCard exercise) => SlotForm(
  exercise: exercise.id,
  name: typedText(exercise.name),
  groups: const [
    GroupForm(
      role: RoleWork(),
      sets: 3,
      untilRpe: false,
      reps: RepsFixed(reps: 8),
      load: LoadFormOpen(),
      drops: [],
    ),
  ],
  note: typedText(''),
  rules: const [],
);

/// The exercise at [at] once more after it, with a working weight of its own.
PlanDraft copySlot(PlanDraft draft, SlotAt at) {
  final (tracks, copy) = _ownTrack(draft, draft.slot(at)!);
  return tracks.withSlots(at.day, (slots) => inserted(slots, at.slot + 1, [copy]));
}

/// The day at [at] once more after it. Its exercises get working weights of their own.
PlanDraft copyDay(PlanDraft draft, DayAt at) {
  final day = draft.day(at)!;
  var now = draft;
  final slots = <SlotForm>[];
  for (final slot in day.slots) {
    final (next, copy) = _ownTrack(now, slot);
    now = next;
    slots.add(copy);
  }
  return now.withDays(at.run, (days) {
    final name = _nextName(day.name.text, {for (final one in days) one.name.text.trim()});
    final copy = DayForm(name: typedText(name), minutes: day.minutes, slots: slots);
    return inserted(days, at.day + 1, [copy]);
  });
}

/// "Bench 2" after "Bench", "Day 5" after "Day 1" when there are four. A day without a name
/// stays without one.
String _nextName(String name, Set<String> taken) {
  final own = name.trim();
  if (own.isEmpty) return '';
  final numbered = RegExp(r'^(.*\s|第\s*)\d{1,3}(\s*天)?$').firstMatch(own);
  final before = numbered?.group(1) ?? '$own ', after = numbered?.group(2) ?? '';
  var n = 2;
  while (taken.contains('$before$n$after')) {
    n++;
  }
  return '$before$n$after';
}

/// The block at [at] once more after it. An exercise that is there in every week keeps one
/// working weight in the copy, another one than in the first block.
PlanDraft copyBlock(PlanDraft draft, int at) {
  final block = draft.blocks[at];
  final ids = <String, String>{};
  void use(String? track) {
    final own = draft.track(track);
    if (own == null || ids.containsKey(own.id)) return;
    ids[own.id] = 'track-${newId()}';
    if (own.start case StartFormOfTrack(track: final other)) use(other);
  }

  for (final run in block.runs) {
    for (final day in run.week.days) {
      for (final slot in day.slots) {
        use(slot.track);
      }
    }
  }
  SlotForm moved(SlotForm slot) =>
      ids[slot.track] == null ? slot : slot.copyWith(track: () => ids[slot.track]);
  final copy = block.copyWith(
    runs: [
      for (final run in block.runs)
        run.withWeek(
          run.week.copyWith(
            days: [
              for (final day in run.week.days) day.copyWith(slots: [...day.slots.map(moved)]),
            ],
          ),
        ),
    ],
  );
  final tracks = [
    for (final MapEntry(:key, :value) in ids.entries)
      if (draft.track(key) case final track?)
        track.copyWith(
          id: value,
          start: switch (track.start) {
            final StartFormOfTrack start => start.copyWith(track: ids[start.track]),
            final start => start,
          },
        ),
  ];
  return PlanDraft(
    draft.base.copyWith(tracks: [...draft.base.tracks, ...tracks]),
    inserted(draft.blocks, at + 1, [copy]),
  );
}

(PlanDraft, SlotForm) _ownTrack(PlanDraft draft, SlotForm slot) {
  final track = draft.track(slot.track);
  if (track == null) return (draft, slot);
  final id = 'track-${newId()}';
  return (draft.withTrack(track.copyWith(id: id)), slot.copyWith(track: () => id));
}

/// Another exercise in the place of one, with the same sets. When the plan has the old one
/// in more places, asks where.
Future<void> replaceExercise(BuildContext context, PlanEditor editor, SlotAt at) async {
  final s = editor.s;
  final old = editor.draft!.slot(at)!;
  final next = await pickOneExercise(
    context,
    title: s.es('replace'),
    eyebrow: s.es('replaceOne', {'name': old.name.text}),
  );
  if (next == null || next.id == old.exercise || !context.mounted) return;
  final others = editor.draft!.slots.where((one) => one.$2.exercise == old.exercise).length - 1;
  var all = false;
  if (others > 0) {
    final answer = await showFittinDialog<bool>(
      context,
      title: s.es('replaceWhere'),
      body: s.en('replaceOthers', others, {'name': old.name.text}),
      actions: [
        DialogAction(s.es('onlyHere'), false),
        DialogAction(s.es('everywhere'), true, primary: true),
      ],
    );
    if (answer == null) return;
    all = answer;
  }
  SlotForm swap(SlotForm slot) => slot.copyWith(
    exercise: next.id,
    name: typedText(next.name),
    // The library says what the new one is done with.
    equipment: () => null,
  );
  editor.change(
    (draft) => all
        ? draft.withEverySlot((slot) => slot.exercise == old.exercise ? swap(slot) : slot)
        : draft.withSlot(at, swap),
    undo: s.es('replaced', {'old': old.name.text, 'new': next.name}),
  );
}

/// What can be done with a day.
Future<void> showDayOptions(
  BuildContext context,
  PlanEditor editor,
  DayAt at, {
  VoidCallback? onGone,
}) async {
  final s = editor.s;
  final draft = editor.draft!;
  final day = draft.day(at)!;
  final days = draft.run(at.run)!.week.days;
  final name = dayName(s, day, at.day);
  void move(int to) =>
      editor.change((draft) => draft.withDays(at.run, (days) => moved(days, at.day, to)));
  await showRows(
    context,
    title: name,
    eyebrow: runText(s, draft, at.run),
    rows: [
      RowOf(
        Icons.schedule_rounded,
        s.es('dayMinutes'),
        () => _askMinutes(context, editor, at),
        key: const Key('day-minutes'),
        sub: day.minutes == null ? s.es('dayMinutesAuto') : s.ps('minutes', {'n': day.minutes}),
        more: true,
      ),
      RowOf(
        Icons.control_point_duplicate_rounded,
        s.es('duplicate'),
        () => editor.change((draft) => copyDay(draft, at)),
        key: const Key('day-copy'),
      ),
      RowOf(
        Icons.table_chart_outlined,
        PlanTableWords(s).addTitle,
        () async {
          final slots = await exercisesFromTable(context, day: dayName(s, day, at.day));
          if (slots == null || slots.isEmpty) return;
          editor.change(
            (draft) => draft.withSlots(at, (old) => [...old, ...slots]),
            undo: PlanTableWords(s).added(slots.length),
          );
        },
        key: const Key('day-table'),
        more: true,
      ),
      // On the page of the day its place is not in sight.
      if (onGone == null && at.day > 0)
        RowOf(Icons.arrow_upward_rounded, s.es('moveUp'), () => move(at.day - 1)),
      if (onGone == null && at.day < days.length - 1)
        RowOf(Icons.arrow_downward_rounded, s.es('moveDown'), () => move(at.day + 1)),
      if (days.length > 1)
        RowOf(
          Icons.delete_outline_rounded,
          s.es('delete'),
          () {
            onGone?.call();
            editor.change(
              (draft) => draft.withDays(at.run, (days) => without(days, at.day)).tidied(),
              undo: s.es('deleted', {'name': name}),
            );
          },
          key: const Key('day-delete'),
          danger: true,
        ),
    ],
  );
}

Future<void> _askMinutes(BuildContext context, PlanEditor editor, DayAt at) {
  final s = editor.s;
  void set(int? minutes) =>
      editor.change((draft) => draft.withDay(at, (day) => day.copyWith(minutes: () => minutes)));
  return showFittinSheet<void>(
    context,
    title: s.es('dayMinutes'),
    builder: (context) => ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final minutes = editor.draft?.day(at)?.minutes;
        final now = minutes ?? 60;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.es('dayMinutesHelp'),
              style: context.type.body.copyWith(color: context.tokens.fgDim),
            ),
            const SizedBox(height: Space.x4),
            Center(
              child: SmallStepper(
                value: minutes == null ? '—' : '$minutes',
                unit: minutes == null ? null : s.es('min'),
                width: 120,
                minusLabel: s.t('less'),
                plusLabel: s.t('more'),
                onMinus: now > 5 ? () => set(now - 5) : null,
                onPlus: () => set(minutes == null ? now : now + 5),
              ),
            ),
            const SizedBox(height: Space.x3),
            Center(
              child: TextAction(
                label: s.es('dayMinutesAuto'),
                onPressed: minutes == null ? null : () => set(null),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.number,
    required this.draft,
    required this.slot,
    required this.problem,
    required this.onTap,
    required this.grip,
  });

  final int number;
  final PlanDraft draft;
  final SlotForm slot;
  final PlanProblem? problem;
  final VoidCallback onTap;
  final Widget grip;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final track = draft.track(slot.track);
    final tables = draft.takesFromTrack(slot) ? PlanDraft.tables(track!) : const [0];
    final lines = workLines(s, draft, slot, draft.groupsOf(slot));
    final warm = countSets(draft.groupsOf(slot).where((group) => !isWork(group)));
    final tags = [
      ?slot.tier,
      if (slot.superset case final label?) s.es('turnsTag', {'label': label}),
    ];
    return FittinCard(
      key: Key('slot-card-$number'),
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Space.card, Space.x3, Space.x1, Space.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: Space.x2, bottom: Space.x1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: Space.x2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(slot.name.text, style: type.heading),
                      for (final tag in tags)
                        Text(
                          tag,
                          style: type.label.copyWith(color: t.accent, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.x1),
                  if (lines.isEmpty)
                    Text(s.es('noSetsYet'), style: type.label.copyWith(color: t.fgMuted)),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: line.sets, style: type.numInline),
                            TextSpan(
                              text: '   ${line.load}',
                              style: type.label.copyWith(
                                color: t.fgMuted,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (tables.length > 1 || warm > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        [
                          if (tables.length > 1) s.es('nSteps', {'n': tables.length}),
                          if (warm > 0) s.pn('warmups', warm),
                        ].join(' · '),
                        style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                      ),
                    ),
                  if (problem case final problem?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        faultText(s, problem.fault),
                        style: type.label.copyWith(color: t.warning),
                      ),
                    ),
                ],
              ),
            ),
          ),
          grip,
        ],
      ),
    );
  }
}

/// A page whose place was deleted or undone meanwhile. Nothing to see but the way back.
class PlaceIsGone extends StatelessWidget {
  const PlaceIsGone({super.key});

  @override
  Widget build(BuildContext context) => EditorPage(
    crumbs: [
      Crumb(context.s.es('plan'), () => Navigator.of(context).pop(), icon: Icons.layers_outlined),
    ],
    slivers: [
      inPage(
        Padding(
          padding: const EdgeInsets.only(top: Space.x10),
          child: EmptyState(
            icon: Icons.undo_rounded,
            title: context.s.es('goneTitle'),
            body: context.s.es('goneBody'),
          ),
        ),
      ),
    ],
  );
}
