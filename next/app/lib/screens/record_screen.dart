/// A finished workout as it was recorded, with what the program did with it.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'correct_sheet.dart';
import 'session_logic.dart';
import 'session_screen.dart';
import 'shared.dart';
import 'summary_screen.dart';

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key, required this.workoutId});

  final String workoutId;

  @override
  State<RecordScreen> createState() => RecordScreenState();
}

class RecordScreenState extends State<RecordScreen> {
  WorkoutView? view;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final loaded = await app.attempt(() => app.core.workout(widget.workoutId), retry: again(_load));
    if (loaded != null && mounted) setState(() => view = loaded);
  }

  /// Opens the workout again, so it can be trained on; it counts again once finished.
  /// [id] is given when trying again, so the core opens it once.
  Future<void> continueIt({String? id}) async {
    final app = context.appRead;
    final made = id ?? newId();
    final opened = await app.attempt(
      () => app.core.command(workout: widget.workoutId, id: made, changes: const [ChangeReopen()]),
      retry: again(() => continueIt(id: made)),
    );
    if (opened == null || !mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(workoutId: opened.id, initial: opened),
      ),
    );
  }

  /// A set of a finished workout is corrected through a preview; nothing opens again.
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
    showSheet<void>(
      context,
      title: s.t('menu'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MenuItem(
            icon: Icons.play_arrow_rounded,
            label: s.t('continueThis'),
            onTap: () {
              Navigator.of(sheet).pop();
              continueIt();
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(44, 0, 8, 8),
            child: Muted(s.t('continueThisSub')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final view = this.view;
    if (view == null) {
      return Screen(
        title: s.t('history'),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final end = view.finishedAt;
    final when =
        '${dateText(s, view.startedAt)} · ${timeText(view.startedAt)}'
        '${end == null ? '' : '–${timeText(end)}'}';
    return Screen(
      title: workoutTitle(context, view.title),
      subtitle: Text(when),
      actions: [
        IconButton(
          tooltip: s.t('menu'),
          icon: const Icon(Icons.more_vert_rounded),
          onPressed: _menu,
        ),
      ],
      body: Scroll(
        children: [
          if (view.status is StatusFinished)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Muted(s.t('tapToCorrect')),
            ),
          for (final entry in view.entries)
            _EntryRecord(
              entry: entry,
              onTap: view.status is StatusFinished ? (set) => correct(entry, set) : null,
            ),
          if (view.note.isNotEmpty) Panel(child: Text(view.note)),
          WorkoutOutcome(view: view, title: s.t('effectsTitle'), openOnly: true),
        ],
      ),
    );
  }
}

class _EntryRecord extends StatelessWidget {
  const _EntryRecord({required this.entry, this.onTap});

  final EntryView entry;
  final void Function(SetView set)? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.exercise.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              if (entry.skipped) Tag(s.t('skippedTag')),
            ],
          ),
          if (entry.swappedFrom != null)
            Muted(s.t('swappedFrom', {'name': entry.swappedFrom!.name})),
          if (entry.note.isNotEmpty) Muted('✎ ${entry.note}'),
          const SizedBox(height: 6),
          for (final set in entry.sets)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: p.bg,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: Key('set-${set.id}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: onTap == null ? null : () => onTap!(set),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Opacity(
                      opacity: set.done == null ? 0.6 : 1,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 68,
                            child: Text(
                              kindWord(s, kindOf(entry, set)),
                              style: TextStyle(
                                fontSize: 13,
                                color: p.fgDim,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  set.done == null
                                      ? aimText(s, set)
                                      : doneText(s, set.done!, timed: isTimed(set)),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: set.done == null
                                        ? FontWeight.w500
                                        : FontWeight.w700,
                                    fontFeatures: tabular,
                                  ),
                                ),
                                if (set.note.isNotEmpty) Muted('✎ ${set.note}', size: 12.5),
                              ],
                            ),
                          ),
                          if (set.done == null)
                            Muted(s.t('leftOut'), size: 13)
                          else if (missed(set))
                            Muted(
                              s.t('repsOf', {
                                'n': set.done!.reps,
                                'of': minReps(set.planned?.reps),
                              }),
                              size: 13,
                            )
                          else
                            Icon(Icons.check_rounded, color: p.accent, size: 22),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
