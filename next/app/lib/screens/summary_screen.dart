/// After Finish: what was done, what was left out, and what the program does with it.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'session_logic.dart';
import 'session_screen.dart';
import 'shared.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, required this.view});

  final WorkoutView view;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  bool _undoing = false;

  /// Finish was one tap without a question, so it can be taken back here.
  /// [id] is given when trying again, so the core undoes once.
  Future<void> _undo({String? id}) async {
    final command = widget.view.undo;
    if (command == null || _undoing) return;
    _undoing = true;
    final app = context.appRead;
    final made = id ?? newId();
    final back = await app.attempt(
      () => app.core.command(
        workout: widget.view.id,
        id: made,
        changes: [ChangeUndo(command: command)],
      ),
      retry: again(() => _undo(id: made)),
    );
    _undoing = false;
    if (back == null || !mounted) return;
    app.say(app.s.t('undone'));
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(workoutId: back.id, initial: back),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final view = widget.view;
    final minutes = minutesBetween(view.startedAt, view.finishedAt ?? view.startedAt);
    return Screen(
      title: s.t('saved'),
      subtitle: Text('${workoutTitle(context, view.title)} · ${s.t('minN', {'n': minutes})}'),
      back: false,
      actions: [
        IconButton(
          tooltip: s.t('undo'),
          onPressed: view.undo == null ? null : _undo,
          icon: const Icon(Icons.undo_rounded),
        ),
      ],
      body: Scroll(children: [WorkoutOutcome(view: view)]),
      bottom: BigButton(
        key: const Key('back-today'),
        label: s.t('backToday'),
        onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
      ),
    );
  }
}

/// The counts, the sets left out, the effects and the questions of a finished workout.
class WorkoutOutcome extends StatelessWidget {
  const WorkoutOutcome({super.key, required this.view, this.title, this.openOnly = false});

  final WorkoutView view;
  final String? title;

  /// Only the questions still waiting for an answer: for a workout of the past.
  final bool openOnly;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final done = doneCount(view);
    final left = openCount(view);
    final leftOut = [
      for (final entry in view.entries)
        if (entry.sets.any((set) => set.done == null))
          '${entry.exercise.name} (${entry.sets.where((set) => set.done == null).length})',
    ];
    final lines = [
      for (final effect in view.effects)
        if (effectText(s, effect) case final text?) (text: text, up: effectUp(effect)),
    ];
    final questions = [
      for (final effect in view.effects)
        if (effect is EffectAsked) effect.value,
    ];
    final own = view.title.isEmpty && !view.entries.any((entry) => entry.planned);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Stat(value: done, label: s.t('setsDoneLbl')),
                  _Stat(value: left, label: s.t('setsLeftLbl')),
                ],
              ),
              if (leftOut.isNotEmpty) ...[
                const SizedBox(height: 8),
                Muted('${s.t('leftList')}: ${leftOut.join(', ')}. ${s.t('leftKept')}'),
              ],
            ],
          ),
        ),
        Panel(
          key: const Key('effects'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Heading(title ?? s.t('whatProgram')),
              if (lines.isEmpty)
                Muted(own ? s.t('ownMovesNothing') : s.t('nothingChanges'), size: 15),
              for (var i = 0; i < lines.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: i == 0 ? null : Border(top: BorderSide(color: p.borderSubtle)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        lines[i].up ? Icons.arrow_upward_rounded : Icons.remove_rounded,
                        size: 20,
                        color: lines[i].up ? p.accent : p.fgMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          lines[i].text,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: lines[i].up ? FontWeight.w600 : FontWeight.w400,
                            fontFeatures: tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (questions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              s.t('aQuestion'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          for (final question in questions)
            if (!openOnly || _stillOpen(context, question))
              ProposalCard(key: ValueKey(question.key), proposal: question),
        ],
      ],
    );
  }

  /// A question that was answered on another screen is not asked again.
  static bool _stillOpen(BuildContext context, ProposalView question) {
    final open = context.app.home?.run?.proposals ?? const <ProposalView>[];
    return open.any((proposal) => proposal.key == question.key);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w800,
              fontFeatures: tabular,
            ),
          ),
          Muted(label, size: 14),
        ],
      ),
    );
  }
}
