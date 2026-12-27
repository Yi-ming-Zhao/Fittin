/// The sheets of the session: the exercises and the menu of one, last time, notes, and the
/// questions before finishing and discarding.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_sheets.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'session_screen.dart';

// ---- Menus ----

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

// ---- The exercises ----

/// Every exercise of the workout with how far it is: tap to go there, ⋯ for the rest.
Future<void> showExercises(BuildContext context, SessionState state) {
  final s = context.appRead.s;
  return showFittinSheet<void>(
    context,
    title: s.ss('exercises'),
    eyebrow: state.view == null ? null : workoutTitle(s, state.view!.title),
    builder: (sheet) => ExerciseList(state: state, sheet: sheet),
  );
}

class ExerciseList extends StatefulWidget {
  const ExerciseList({super.key, required this.state, this.sheet});

  final SessionState state;

  /// The sheet it is in, which a tap closes. On a wide screen the list stands next to the set.
  final BuildContext? sheet;

  @override
  State<ExerciseList> createState() => _ExerciseListState();
}

class _ExerciseListState extends State<ExerciseList> {
  /// The order as it was dragged, before the core has it.
  List<String>? _dragged;

  Future<void> _drag(List<String> order, int from, int to) async {
    if (to == from) return;
    final id = order[from];
    final dragged = [...order]..removeAt(from);
    setState(() => _dragged = dragged..insert(to, id));
    await widget.state.moveTo(id, to);
    if (mounted) setState(() => _dragged = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final state = widget.state;
    final view = state.view!;
    final now = state.shownEntry;
    final sheet = widget.sheet;
    void close() {
      if (sheet != null) Navigator.of(sheet).pop();
    }

    final order = _dragged ?? [for (final entry in view.entries) entry.id];
    final entries = [for (final id in order) ?findEntry(view, id)];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ReorderableListView.builder(
            shrinkWrap: true,
            physics: sheet == null ? const NeverScrollableScrollPhysics() : null,
            padding: EdgeInsets.zero,
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, _) => Material(
              type: MaterialType.transparency,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.tokens.surfaceHi,
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: child,
              ),
            ),
            onReorderItem: (from, to) => _drag(order, from, to),
            itemCount: entries.length,
            itemBuilder: (context, i) {
              final entry = entries[i];
              return Padding(
                key: ValueKey(entry.id),
                padding: const EdgeInsets.symmetric(vertical: Space.x1),
                child: _ExerciseRow(
                  entry: entry,
                  index: entries.length > 1 ? i : null,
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
                ),
              );
            },
          ),
        ),
        const SizedBox(height: Space.x3),
        SecondaryButton(
          icon: Icons.add_rounded,
          label: s.t('addExercise'),
          onPressed: () {
            close();
            state.addExercise();
          },
        ),
      ],
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.entry,
    required this.index,
    required this.group,
    required this.current,
    required this.onTap,
    required this.onMenu,
  });

  final EntryView entry;

  /// Its place in the list, for the handle; null when there is nothing to change places
  /// with.
  final int? index;
  final String? group;
  final bool current;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final (done, all) = workOf(entry);
    final finished = all > 0 && done == all;
    final work = entry.sets.where((set) => set.role is! RoleWarmup).firstOrNull;
    final sub = entry.skipped
        ? s.t('skippedTag')
        : [?group, if (work != null) shortAim(s, entry, work)].join(' · ');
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
          if (index case final index?)
            ReorderableDragStartListener(
              index: index,
              child: Semantics(
                label: s.ss('dragHandle', {'name': entry.exercise.name}),
                child: SizedBox(
                  key: Key('drag-${entry.id}'),
                  width: Targets.min,
                  height: Targets.gym,
                  child: Icon(Icons.drag_handle_rounded, size: 20, color: t.fgFaint),
                ),
              ),
            ),
          Expanded(
            child: Pressable(
              key: Key('exercise-${entry.id}'),
              onTap: onTap,
              haptic: Haptic.selection,
              borderRadius: BorderRadius.circular(Radii.card),
              semanticLabel: '${s.ss('jumpTo', {'name': entry.exercise.name})}, $done/$all',
              excludeChildSemantics: true,
              child: Padding(
                padding: EdgeInsets.fromLTRB(index == null ? Space.x4 : 0, Space.x3, 0, Space.x3),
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
                      '$done / $all',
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (entry.lastTimeOtherDay)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.x2),
                  child: Text(s.ss('lastOtherNote'), style: type.label.copyWith(color: t.fgMuted)),
                ),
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

/// How the lifter sets up for an exercise in their gym, on one line.
Future<String?> askSetup(BuildContext context, {required String name, required String text}) {
  final s = context.appRead.s;
  return showFittinSheet<String>(
    context,
    title: s.ss('setup'),
    eyebrow: name,
    builder: (_) =>
        _Note(text: text, short: true, hint: s.ss('setupHint'), about: s.ss('setupWhere')),
  );
}

/// Owns its text, so it lives as long as the sheet, closing animation included.
class _Note extends StatefulWidget {
  const _Note({required this.text, this.short = false, this.hint, this.about});

  final String text;

  /// One line of at most 80 characters, not a text.
  final bool short;
  final String? hint;
  final String? about;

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
            minLines: widget.short ? 1 : 3,
            maxLines: widget.short ? 1 : 6,
            maxLength: widget.short ? 80 : 400,
            style: context.type.body,
            decoration: InputDecoration(
              hintText: widget.hint ?? s.t('notePh'),
              helperText: widget.about,
              helperMaxLines: 3,
            ),
          ),
          const SizedBox(height: Space.x2),
          PrimaryButton(
            label: widget.short ? s.ss('setupSave') : s.t('saveNote'),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          ),
        ],
      ),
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
      (name: entry.exercise.name, done: workOf(entry).$1, all: workOf(entry).$2),
  ].where((line) => line.done < line.all).toList();
  final yes = await showFittinSheet<bool>(
    context,
    title: s.ss('finishTitle'),
    eyebrow: workoutTitle(s, view.title),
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
                ? s.sn('finishAllDone', workDone(view))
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
                                '${line.done} / ${line.all}',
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
