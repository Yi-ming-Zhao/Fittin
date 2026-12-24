/// The sheets of the session: the exercises, the menus, the number pads, the whole RPE
/// scale, last time, notes, choosing an exercise, and the questions before finishing and
/// discarding.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../screens/shared.dart' show workoutTitle;
import 'session_logic.dart';
import 'session_screen.dart';
import 'session_strings.dart';

// ---- Menus ----

/// One line of a menu; the sheet closes before it runs.
typedef MenuLine = ({IconData icon, String label, String? sub, bool danger, VoidCallback onTap});

MenuLine menuLine(
  IconData icon,
  String label,
  VoidCallback onTap, {
  String? sub,
  bool danger = false,
}) => (icon: icon, label: label, sub: sub, danger: danger, onTap: onTap);

Future<void> showMenuSheet(
  BuildContext context, {
  required String title,
  String? eyebrow,
  required List<MenuLine> lines,
  List<(String, List<MenuLine>)> more = const [],
  String? lead,
  Widget? bottom,
}) => showFittinSheet<void>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (sheet) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lead != null) ...[Eyebrow(lead), const SizedBox(height: Space.x3)],
        _MenuLines(sheet: sheet, lines: lines),
        for (final (title, lines) in more) ...[
          SectionLabel(title, top: Space.x5),
          _MenuLines(sheet: sheet, lines: lines),
        ],
        if (bottom != null) ...[const SizedBox(height: Space.x5), bottom],
      ],
    ),
  ),
);

class _MenuLines extends StatelessWidget {
  const _MenuLines({required this.sheet, required this.lines});

  final BuildContext sheet;
  final List<MenuLine> lines;

  @override
  Widget build(BuildContext context) => RowGroup(
    children: [
      for (final line in lines)
        SettingsRow(
          icon: line.icon,
          label: line.label,
          sub: line.sub,
          danger: line.danger,
          chevron: false,
          onTap: () {
            Navigator.of(sheet).pop();
            line.onTap();
          },
        ),
    ],
  );
}

/// The ⋯ of the workout.
Future<void> showWorkoutMenu(BuildContext context, SessionState state) {
  final s = context.appRead.s;
  final view = state.view;
  if (view == null) return Future.value();
  final now = state.current;
  return showMenuSheet(
    context,
    title: s.t('menu'),
    eyebrow: workoutTitle(context, view.title),
    lines: now == null ? _workoutLines(s, state, view) : setLines(s, state, now),
    more: [if (now != null) (s.ss('menuWorkout'), _workoutLines(s, state, view))],
    lead: now == null ? null : '${s.ss('menuSet')} · ${setLabel(s, now.entry, now.set)}',
    bottom: StatefulBuilder(
      builder: (context, redraw) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Eyebrow(s.ss('menuMode')),
          const SizedBox(height: Space.x3),
          FittinSegmented<LogMode>(
            value: state.mode,
            options: [(LogMode.card, s.ss('modeCard')), (LogMode.classic, s.ss('modeClassic'))],
            onChanged: (mode) {
              state.setMode(mode);
              redraw(() {});
            },
          ),
          const SizedBox(height: Space.x2),
          Text(
            s.ss(state.mode == LogMode.card ? 'modeCardSub' : 'modeClassicSub'),
            style: context.type.label.copyWith(color: context.tokens.fgMuted),
          ),
        ],
      ),
    ),
  );
}

List<MenuLine> _workoutLines(Strings s, SessionState state, WorkoutView view) => [
  menuLine(Icons.add_rounded, s.t('addExercise'), state.addExercise),
  menuLine(
    Icons.sticky_note_2_outlined,
    s.t('workoutNote'),
    state.note,
    sub: view.note.isEmpty ? null : view.note,
  ),
  menuLine(Icons.delete_outline_rounded, s.t('discardWorkout'), state.discard, danger: true),
];

Future<void> showExerciseMenu(BuildContext context, SessionState state, String entryId) {
  final s = context.appRead.s;
  final view = state.view;
  final entry = view == null ? null : findEntry(view, entryId);
  if (view == null || entry == null) return Future.value();
  final at = view.entries.indexWhere((other) => other.id == entryId);
  return showMenuSheet(
    context,
    title: entry.exercise.name,
    lines: [
      menuLine(Icons.add_rounded, s.t('addSet'), () => state.addSet(entryId)),
      menuLine(
        Icons.sticky_note_2_outlined,
        s.t(entry.note.isEmpty ? 'addNote' : 'editNote'),
        () => state.note(entry: entryId),
      ),
      if (!entry.skipped)
        menuLine(Icons.swap_horiz_rounded, s.t('swapEx'), () => state.swap(entryId)),
      menuLine(
        entry.skipped ? Icons.undo_rounded : Icons.redo_rounded,
        s.t(entry.skipped ? 'unskipEx' : 'skipEx'),
        () => state.skipExercise(entryId),
      ),
      if (at > 0)
        menuLine(Icons.arrow_upward_rounded, s.t('moveUp'), () => state.move(entryId, -1)),
      if (at < view.entries.length - 1)
        menuLine(Icons.arrow_downward_rounded, s.t('moveDown'), () => state.move(entryId, 1)),
    ],
  );
}

/// The menu of one set, by holding its row in the classic list.
Future<void> showSetMenu(BuildContext context, SessionState state, String setId) {
  final s = context.appRead.s;
  final view = state.view;
  final found = view == null ? null : findSet(view, setId);
  if (found == null) return Future.value();
  return showMenuSheet(
    context,
    title: setLabel(s, found.entry, found.set),
    eyebrow: found.entry.exercise.name,
    lines: setLines(s, state, found),
  );
}

List<MenuLine> setLines(Strings s, SessionState state, Found found) {
  final (:entry, :set) = found;
  return [
    if (set.planned != null)
      menuLine(Icons.info_outline_rounded, s.t('whyWeight'), () => state.showWhyOf(set.id)),
    menuLine(
      Icons.sticky_note_2_outlined,
      s.t(set.note.isEmpty ? 'addSetNote' : 'setNote'),
      () => state.note(set: set.id),
      sub: set.note.isEmpty ? null : set.note,
    ),
    menuLine(Icons.add_rounded, s.t('addSetAfter'), () => state.addSet(entry.id, after: set.id)),
    if (set.done != null)
      menuLine(Icons.remove_done_rounded, s.t('markNotDone'), () => state.clearSet(set.id))
    else if (isSkipped(set))
      menuLine(Icons.undo_rounded, s.t('unskipEx'), () => state.unskipSet(set.id)),
    if (set.planned == null)
      menuLine(
        Icons.delete_outline_rounded,
        s.t('removeSet'),
        () => state.removeSet(set.id),
        danger: true,
      ),
  ];
}

// ---- The exercises ----

/// Every exercise of the workout with how far it is: tap to go there, ⋯ for the rest.
Future<void> showExercises(BuildContext context, SessionState state) {
  final s = context.appRead.s;
  return showFittinSheet<void>(
    context,
    title: s.ss('exercises'),
    eyebrow: state.view == null ? null : workoutTitle(context, state.view!.title),
    builder: (sheet) => _Exercises(state: state, sheet: sheet),
  );
}

class _Exercises extends StatelessWidget {
  const _Exercises({required this.state, required this.sheet});

  final SessionState state;
  final BuildContext sheet;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final view = state.view;
    if (view == null) return const SizedBox.shrink();
    final now = state.shownEntry;
    void close() => Navigator.of(sheet).pop();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: view.entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: Space.x2),
            itemBuilder: (context, i) {
              final entry = view.entries[i];
              return _ExerciseRow(
                entry: entry,
                group: groupLabel(view, entry),
                current: entry.id == now?.id,
                onTap: () {
                  close();
                  state.openExercise(entry.id);
                },
                onMenu: () {
                  close();
                  showExerciseMenu(state.context, state, entry.id);
                },
              );
            },
          ),
        ),
        const SizedBox(height: Space.x4),
        Row(
          children: [
            if (now != null && !now.skipped) ...[
              Expanded(
                child: SecondaryButton(
                  icon: Icons.swap_horiz_rounded,
                  label: s.ss('replaceShort'),
                  onPressed: () {
                    close();
                    state.swap(now.id);
                  },
                ),
              ),
              const SizedBox(width: Space.x2),
            ],
            Expanded(
              child: SecondaryButton(
                icon: Icons.add_rounded,
                label: s.ss('addShort'),
                onPressed: () {
                  close();
                  state.addExercise();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.entry,
    required this.group,
    required this.current,
    required this.onTap,
    required this.onMenu,
  });

  final EntryView entry;
  final String? group;
  final bool current;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final done = entry.sets.where((set) => set.done != null).length;
    final all = entry.sets.length;
    final finished = all > 0 && done == all;
    final work = entry.sets.where((set) => set.role is! RoleWarmup).firstOrNull;
    final sub = entry.skipped
        ? s.t('skippedTag')
        : [?group, if (work != null) shortAim(work, bodyweight: s.ss('bw'))].join(' · ');
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        color: current ? t.accentDim : null,
        border: Border.all(
          color: current ? t.accent.withValues(alpha: 0.6) : t.borderHi,
          width: hairline(context),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              key: Key('exercise-${entry.id}'),
              onTap: onTap,
              haptic: Haptic.selection,
              borderRadius: BorderRadius.circular(Radii.card),
              semanticLabel: '${s.ss('jumpTo', {'name': entry.exercise.name})}, $done/$all',
              excludeChildSemantics: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, 0, Space.x3),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.exercise.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: type.heading.copyWith(color: entry.skipped ? t.fgMuted : t.fg),
                          ),
                          if (sub.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.label.copyWith(
                                color: entry.skipped ? t.setSkipped : t.fgMuted,
                                fontFeatures: type.numInline.fontFeatures,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.x2),
                    if (finished) ...[
                      Icon(Icons.check_rounded, size: 18, color: t.success),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '$done/$all',
                      style: type.numInline.copyWith(color: finished ? t.success : t.fgDim),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Pressable(
            onTap: onMenu,
            overlay: false,
            haptic: Haptic.selection,
            tooltip: s.t('exOptions', {'name': entry.exercise.name}),
            semanticLabel: s.t('exOptions', {'name': entry.exercise.name}),
            excludeChildSemantics: true,
            child: SizedBox.square(
              dimension: Targets.gym,
              child: Icon(Icons.more_horiz_rounded, size: 22, color: t.fgDim),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Numbers ----

typedef PadWeight = ({double value, String unit});

/// The weight on big keys, in kg or lb. Null when closed.
Future<PadWeight?> showWeightPad(
  BuildContext context, {
  required String title,
  required String eyebrow,
  String? message,
  double? value,
  required String unit,
  List<QuickValue> quick = const [],
}) => showFittinSheet<PadWeight>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (sheet) => SingleChildScrollView(
    child: _WeightPad(
      message: message,
      value: value,
      unit: unit,
      quick: quick,
      onDone: (value, unit) => Navigator.of(sheet).pop((value: value, unit: unit)),
      onClose: () => Navigator.of(sheet).pop(),
    ),
  ),
);

class _WeightPad extends StatefulWidget {
  const _WeightPad({
    required this.message,
    required this.value,
    required this.unit,
    required this.quick,
    required this.onDone,
    required this.onClose,
  });

  final String? message;
  final double? value;
  final String unit;
  final List<QuickValue> quick;
  final void Function(double value, String unit) onDone;
  final VoidCallback onClose;

  @override
  State<_WeightPad> createState() => _WeightPadState();
}

class _WeightPadState extends State<_WeightPad> {
  late String unit = widget.unit;

  /// The weight the pad starts with, in [unit], to a tenth.
  double? get _value {
    final value = widget.value;
    if (value == null || unit == widget.unit) return value;
    final other = unit == 'lb' ? value * 2.2046226218 : value / 2.2046226218;
    return (other * 10).round() / 10;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final value = _value;
    return NumberPad(
      key: ValueKey(unit),
      initial: value == null ? null : number(value),
      unit: unit,
      units: const ['kg', 'lb'],
      onUnit: (next) => setState(() => unit = next),
      // "Last 100" is in the set's own unit.
      quick: unit == widget.unit ? widget.quick : const [],
      message: widget.message,
      doneLabel: s.t('set'),
      onDone: (text) {
        final typed = double.tryParse(text);
        typed == null ? widget.onClose() : widget.onDone(typed, unit);
      },
      onQuick: (value) => widget.onDone(value, unit),
    );
  }
}

/// Reps, or seconds. Null when closed.
Future<double?> showRepsPad(
  BuildContext context, {
  required String title,
  required String eyebrow,
  String? message,
  double? value,
  required String unit,
  List<QuickValue> quick = const [],
}) => showFittinSheet<double>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (sheet) => SingleChildScrollView(
    child: NumberPad(
      initial: value == null ? null : number(value),
      decimal: false,
      unit: unit,
      message: message,
      quick: quick,
      doneLabel: context.appRead.s.t('set'),
      onDone: (text) => Navigator.of(sheet).pop(double.tryParse(text)),
      onQuick: (value) => Navigator.of(sheet).pop(value),
    ),
  ),
);

/// The RPE chosen in the picker: [value] null clears it.
class RpeChoice {
  const RpeChoice(this.value);
  final double? value;
}

/// Every RPE from 1 to 10 in half steps, with what the numbers mean.
Future<RpeChoice?> showRpePicker(BuildContext context, {required double? value}) {
  final s = context.appRead.s;
  return showFittinSheet<RpeChoice>(
    context,
    title: s.ss('rpeTitle'),
    eyebrow: 'RPE',
    builder: (sheet) {
      final t = sheet.tokens;
      final type = sheet.type;
      void choose(double? value) => Navigator.of(sheet).pop(RpeChoice(value));
      Widget cell(double rpe) => Expanded(
        child: Pressable(
          key: Key('rpe-${number(rpe)}'),
          onTap: () => choose(rpe),
          haptic: Haptic.selection,
          overlay: false,
          pressedScale: 0.94,
          selected: rpe == value,
          semanticLabel: 'RPE ${number(rpe)}',
          excludeChildSemantics: true,
          child: Container(
            height: Targets.gym,
            margin: const EdgeInsets.all(3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.card),
              color: rpe == value ? t.accentDim : null,
              border: Border.all(color: rpe == value ? t.accent : t.border, width: hairline(sheet)),
            ),
            child: Text(
              number(rpe),
              style: type.numInline.copyWith(color: rpe == value ? t.accent : t.fg),
            ),
          ),
        ),
      );
      // 6 to 10 first: what is used; below them the easy ones, quieter.
      Widget rows(List<double> values) => Column(
        children: [
          for (var i = 0; i < values.length; i += 5)
            Row(
              children: [
                for (var k = i; k < i + 5; k++)
                  k < values.length ? cell(values[k]) : const Expanded(child: SizedBox.shrink()),
              ],
            ),
        ],
      );
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            rows([for (var v = 6.0; v <= 10; v += 0.5) v]),
            const SizedBox(height: Space.x4),
            Eyebrow(s.ss('rpeEasy')),
            const SizedBox(height: Space.x2),
            rows([for (var v = 1.0; v < 6; v += 0.5) v]),
            const SizedBox(height: Space.x4),
            Text(s.t('rpeHelp'), style: type.label.copyWith(color: t.fgMuted)),
            if (value != null) ...[
              const SizedBox(height: Space.x4),
              SecondaryButton(
                key: const Key('rpe-clear'),
                label: s.ss('rpeClear'),
                onPressed: () => choose(null),
              ),
            ],
          ],
        ),
      );
    },
  );
}

// ---- Last time ----

Future<void> showLastTime(BuildContext context, {required EntryView entry}) {
  final s = context.appRead.s;
  return showFittinSheet<void>(
    context,
    title: s.ss('lastTitle'),
    eyebrow: entry.exercise.name,
    builder: (sheet) {
      final t = sheet.tokens;
      final type = sheet.type;
      if (entry.lastTime.isEmpty) {
        return Text(s.ss('lastNone'), style: type.body.copyWith(color: t.fgDim));
      }
      return SingleChildScrollView(
        child: FittinCard(
          padding: const EdgeInsets.symmetric(horizontal: Space.card, vertical: Space.x2),
          child: Column(
            children: [
              for (final (i, done) in entry.lastTime.indexed) ...[
                if (i > 0) Container(height: hairline(sheet), color: t.divider),
                SizedBox(
                  height: Targets.min,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '${i + 1}',
                          style: type.numInline.copyWith(color: t.fgMuted, fontSize: 14),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          done.weight == null
                              ? '${s.ss('bw')} × ${done.reps}'
                              : '${weightText(done.weight!)} × ${done.reps}',
                          style: type.numInline,
                        ),
                      ),
                      if (done.rpe != null)
                        Text(
                          '@${number(done.rpe!)}',
                          style: type.numInline.copyWith(color: t.fgDim),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

// ---- Words ----

/// A note typed by the lifter. Null when the sheet is closed.
Future<String?> askNote(BuildContext context, {required String title, required String text}) =>
    showFittinSheet<String>(
      context,
      title: title,
      builder: (_) => _Note(text: text),
    );

/// Owns its text, so it lives as long as the sheet, closing animation included.
class _Note extends StatefulWidget {
  const _Note({required this.text});

  final String text;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  late final controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: 400,
            style: context.type.body,
            decoration: InputDecoration(hintText: s.t('notePh')),
          ),
          const SizedBox(height: Space.x2),
          PrimaryButton(
            label: s.t('saveNote'),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          ),
        ],
      ),
    );
  }
}

/// An exercise from the core's list, or a new one by the name typed.
Future<ExerciseName?> pickExercise(
  BuildContext context, {
  required String title,
  String? info,
  String? leaveOut,
}) => showFittinSheet<ExerciseName>(
  context,
  title: title,
  tall: true,
  builder: (_) => _ExercisePicker(info: info, leaveOut: leaveOut),
);

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.info, required this.leaveOut});

  final String? info;
  final String? leaveOut;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final _search = TextEditingController();
  List<ExerciseName>? _found;
  Timer? _wait;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _find('');
  }

  @override
  void dispose() {
    _wait?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 150), () => _find(text));
  }

  Future<void> _find(String text) async {
    final app = context.appRead;
    final asked = ++_asked;
    final found = await app.attempt(() => app.core.exercises(text.trim()));
    if (found != null && mounted && asked == _asked) setState(() => _found = found);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final typed = _search.text.trim();
    final found = (_found ?? const <ExerciseName>[]).where((e) => e.id != widget.leaveOut).toList();
    final exact = found.any((e) => e.name.toLowerCase() == typed.toLowerCase());
    Widget row(String label, VoidCallback onTap, {IconData? icon}) => Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      pressedScale: 1,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        padding: const EdgeInsets.symmetric(horizontal: Space.x1),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: t.divider, width: hairline(context)),
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: t.accent),
              const SizedBox(width: Space.x3),
            ],
            Expanded(
              child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: type.body),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.info != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: Text(widget.info!, style: type.label.copyWith(color: t.fgDim)),
          ),
        TextField(
          key: const Key('exercise-search'),
          controller: _search,
          style: type.body,
          onChanged: (text) {
            setState(() {});
            _changed(text);
          },
          decoration: InputDecoration(
            hintText: s.t('searchEx'),
            prefixIcon: Icon(Icons.search_rounded, color: t.fgMuted),
          ),
        ),
        const SizedBox(height: Space.x2),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (typed.isNotEmpty && !exact)
                row(
                  s.t('newExercise', {'name': typed}),
                  () =>
                      Navigator.of(context)
                          .pop(ExerciseName(id: ownExerciseId(typed), name: typed)),
                  icon: Icons.add_rounded,
                ),
              if (_found == null)
                for (var i = 0; i < 6; i++)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: Space.x5),
                    child: Skeleton(height: 14),
                  )
              else if (found.isEmpty && typed.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.x6),
                  child: Text(
                    s.t('noMatch'),
                    textAlign: TextAlign.center,
                    style: type.body.copyWith(color: t.fgMuted),
                  ),
                ),
              for (final exercise in found)
                row(exercise.name, () => Navigator.of(context).pop(exercise)),
            ],
          ),
        ),
      ],
    );
  }
}

// ---- The end ----

/// Before finishing: what is done, and what will count as not done.
Future<bool> confirmFinish(BuildContext context, {required WorkoutView view}) async {
  final s = context.appRead.s;
  final done = doneCount(view);
  final left = notDoneCount(view);
  final open = [
    for (final entry in view.entries)
      (
        name: entry.exercise.name,
        left: notDoneOf(entry),
        all: entry.sets.where((set) => set.role is! RoleWarmup).length,
      ),
  ].where((line) => line.left > 0).toList();
  final yes = await showFittinSheet<bool>(
    context,
    title: s.ss('finishTitle'),
    eyebrow: workoutTitle(context, view.title),
    builder: (sheet) {
      final t = sheet.tokens;
      final type = sheet.type;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            done == 0
                ? s.ss('finishNothing')
                : left == 0
                ? s.sn('finishAllDone', done)
                : s.sn('finishNotDone', left),
            style: type.body.copyWith(color: t.fgDim),
          ),
          if (open.isNotEmpty) ...[
            const SizedBox(height: Space.x4),
            Flexible(
              child: SingleChildScrollView(
                child: FittinCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.card, vertical: Space.x2),
                  child: Column(
                    children: [
                      for (final (i, line) in open.indexed) ...[
                        if (i > 0) Container(height: hairline(sheet), color: t.divider),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: Space.x3),
                          child: Row(
                            children: [
                              Expanded(child: Text(line.name, style: type.body)),
                              const SizedBox(width: Space.x3),
                              Text(
                                '${line.all - line.left} / ${line.all}',
                                style: type.numInline.copyWith(color: t.fgDim),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: Space.x5),
          PrimaryButton(
            key: const Key('finish-yes'),
            height: 64,
            icon: Icons.done_all_rounded,
            label: s.ss('finishIt'),
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: Space.x2),
          SecondaryButton(
            label: s.ss('keepTraining'),
            onPressed: () => Navigator.of(sheet).pop(false),
          ),
        ],
      );
    },
  );
  return yes ?? false;
}

Future<bool> confirmDiscard(BuildContext context, {required int done}) async {
  final s = context.appRead.s;
  final yes = await showFittinDialog<bool>(
    context,
    title: s.t('discardQ'),
    body: s.t('discardBody', {'n': done}),
    actions: [
      DialogAction(s.t('keepTraining'), false),
      DialogAction(s.t('discardWorkout'), true, destructive: true),
    ],
  );
  return yes ?? false;
}
