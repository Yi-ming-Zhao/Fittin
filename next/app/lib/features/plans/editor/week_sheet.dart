/// What can be done with weeks: how many of them are the same, what kind they are, one of
/// them made different, copied, moved, deleted; the block they are in.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../plans_strings.dart';
import 'choice_card.dart';
import 'day_page.dart' show copyBlock;
import 'editor_strings.dart';
import 'editor_words.dart';
import 'plan_draft.dart';
import 'plan_editor.dart';

/// The run to show after the sheet is closed; null: the same one.
Future<RunAt?> showWeekSheet(BuildContext context, PlanEditor editor, RunAt at) async {
  final s = editor.s;
  RunAt? next;
  await showFittinSheet<void>(
    context,
    title: runText(s, editor.draft!, at, kind: false),
    eyebrow: s.es('weekOptions'),
    builder: (_) => _WeekSheet(editor: editor, at: at, onGo: (at) => next = at),
  );
  return next;
}

class _WeekSheet extends StatefulWidget {
  const _WeekSheet({required this.editor, required this.at, required this.onGo});

  final PlanEditor editor;
  final RunAt at;
  final ValueChanged<RunAt> onGo;

  @override
  State<_WeekSheet> createState() => _WeekSheetState();
}

class _WeekSheetState extends State<_WeekSheet> {
  /// Which of the equal weeks gets its own content: the sheet asks for it in place.
  bool _choosing = false;

  PlanEditor get _editor => widget.editor;
  RunAt get _at => widget.at;

  void _change(PlanDraft Function(PlanDraft) change, {String? undo, RunAt? go}) {
    if (go != null) widget.onGo(go);
    if (go != null || undo != null) Navigator.of(context).pop();
    _editor.change(change, undo: undo);
  }

  void _times(int times) => _editor.change(
    (draft) => draft.withRun(
      _at,
      (run) => WeekRun(run.week, [
        ...run.names.take(times),
        for (var i = run.times; i < times; i++) typedText(''),
      ]),
    ),
  );

  void _kind(WeekKind kind) => _editor.change(
    (draft) => draft.withRun(_at, (run) => run.withWeek(run.week.copyWith(kind: kind))),
  );

  /// The week [week] of the run, from 0, gets a run of its own.
  void _split(int week) => _change(
    (draft) => draft.withBlock(_at.block, (block) {
      final run = block.runs[_at.run];
      WeekRun part(int from, int to) {
        final names = run.names.sublist(from, to);
        return WeekRun(run.week.copyWith(name: names.first), names);
      }

      return block.copyWith(
        runs: [
          ...block.runs.take(_at.run),
          if (week > 0) part(0, week),
          part(week, week + 1),
          if (week + 1 < run.times) part(week + 1, run.times),
          ...block.runs.skip(_at.run + 1),
        ],
      );
    }),
    go: RunAt(_at.block, _at.run + (week > 0 ? 1 : 0)),
  );

  void _copy() => _change(
    (draft) => draft.withBlock(_at.block, (block) {
      final week = block.runs[_at.run].week.copyWith(name: typedText(''));
      return block.copyWith(
        runs: inserted(block.runs, _at.run + 1, [
          WeekRun(week, [week.name]),
        ]),
      );
    }),
    go: RunAt(_at.block, _at.run + 1),
  );

  void _move(int by) => _change(
    (draft) => draft.withBlock(
      _at.block,
      (block) => block.copyWith(runs: moved(block.runs, _at.run, _at.run + by)),
    ),
    go: RunAt(_at.block, _at.run + by),
  );

  /// The weeks from here on become a block of their own.
  void _newBlock() => _change(
    (draft) => PlanDraft(draft.base, [
      ...draft.blocks.take(_at.block),
      draft.blocks[_at.block].copyWith(
        runs: draft.blocks[_at.block].runs.sublist(0, _at.run),
        review: const [],
      ),
      BlockDraft(
        name: typedText(''),
        review: draft.blocks[_at.block].review,
        runs: draft.blocks[_at.block].runs.sublist(_at.run),
      ),
      ...draft.blocks.skip(_at.block + 1),
    ]),
    go: RunAt(_at.block + 1, 0),
  );

  /// The whole block once more after this one, with working weights of its own, so that a
  /// change to one of them does not reach the other.
  void _copyBlock() => _change((draft) => copyBlock(draft, _at.block), go: RunAt(_at.block + 1, 0));

  void _delete() {
    final s = _editor.s;
    final draft = _editor.draft!;
    final whole = draft.blocks[_at.block].runs.length == 1;
    _change(
      (draft) =>
          (whole
                  ? PlanDraft(draft.base, without(draft.blocks, _at.block))
                  : draft.withBlock(
                      _at.block,
                      (block) => block.copyWith(runs: without(block.runs, _at.run)),
                    ))
              .tidied(),
      undo: s.es('deleted', {'name': runText(s, draft, _at, kind: false)}),
      go: whole
          ? RunAt(_at.block > 0 ? _at.block - 1 : 0, 0)
          : RunAt(_at.block, _at.run > 0 ? _at.run - 1 : 0),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _editor,
    builder: (context, _) {
      final draft = _editor.draft!;
      final run = draft.run(_at);
      if (run == null) return const SizedBox.shrink();
      return SingleChildScrollView(
        child: _choosing ? _choose(context, draft, run) : _options(context, draft, run),
      );
    },
  );

  Widget _choose(BuildContext context, PlanDraft draft, WeekRun run) {
    final s = context.s;
    final first = draft.firstWeek(_at);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.es('oneWeekHelp'), style: context.type.body.copyWith(color: context.tokens.fgDim)),
        const SizedBox(height: Space.x3),
        Wrap(
          spacing: Space.x2,
          children: [
            for (var i = 0; i < run.times; i++)
              FittinChip(
                key: Key('split-${first + i}'),
                label: '${first + i}',
                number: true,
                onTap: () => _split(i),
              ),
          ],
        ),
        const SizedBox(height: Space.x4),
      ],
    );
  }

  Widget _options(BuildContext context, PlanDraft draft, WeekRun run) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final block = draft.blocks[_at.block];
    final last = _at.run == block.runs.length - 1;
    final alone = draft.runs.length == 1;
    final lifts = [...draft.base.lifts.where((lift) => lift.max is LiftMaxFormOwn)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x3, Space.x3),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.es('howMany'), style: type.body.copyWith(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(
                      s.es('howManySub'),
                      style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x3),
              SmallStepper(
                value: '${run.times}',
                minusLabel: s.es('weekLess'),
                plusLabel: s.es('weekMore'),
                onMinus: run.times > 1 ? () => _times(run.times - 1) : null,
                onPlus: run.times < 52 ? () => _times(run.times + 1) : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.x3),
        FittinSegmented<WeekKind>(
          key: const Key('week-kind'),
          value: run.week.kind,
          options: [
            (const WeekKindNormal(), s.es('kindNormal')),
            (const WeekKindDeload(), s.ps('kindDeload')),
            (const WeekKindTaper(), s.ps('kindTaper')),
            (const WeekKindTest(), s.ps('kindTest')),
          ],
          onChanged: _kind,
        ),
        const SizedBox(height: Space.x3),
        RowGroup(
          children: [
            if (run.times > 1)
              SettingsRow(
                key: const Key('week-split'),
                icon: Icons.call_split_rounded,
                label: s.es('oneWeek'),
                sub: s.es('oneWeekSub'),
                onTap: () => setState(() => _choosing = true),
              ),
            SettingsRow(
              key: const Key('week-copy'),
              icon: Icons.control_point_duplicate_rounded,
              label: s.es('copyWeek'),
              chevron: false,
              onTap: _copy,
            ),
            if (_at.run > 0)
              SettingsRow(
                icon: Icons.arrow_back_rounded,
                label: s.es('weekEarlier'),
                chevron: false,
                onTap: () => _move(-1),
              ),
            if (!last)
              SettingsRow(
                icon: Icons.arrow_forward_rounded,
                label: s.es('weekLater'),
                chevron: false,
                onTap: () => _move(1),
              ),
            if (_at.run > 0)
              SettingsRow(
                key: const Key('week-block'),
                icon: Icons.segment_rounded,
                label: s.es('newBlock'),
                sub: s.es('newBlockSub'),
                chevron: false,
                onTap: _newBlock,
              ),
            SettingsRow(
              key: const Key('block-copy'),
              icon: Icons.library_add_outlined,
              label: s.es('copyBlock'),
              sub: s.es('copyBlockSub'),
              chevron: false,
              onTap: _copyBlock,
            ),
            if (!alone)
              SettingsRow(
                key: const Key('week-delete'),
                icon: Icons.delete_outline_rounded,
                label: s.en('deleteWeeks', run.times),
                danger: true,
                chevron: false,
                onTap: _delete,
              ),
          ],
        ),
        if (draft.blocks.length > 1) ...[
          SectionLabel(s.es('blockIsIn'), top: Space.x5),
          TextFormField(
            key: Key('block-name-${_at.block}'),
            initialValue: block.name.text,
            style: type.body,
            decoration: InputDecoration(hintText: s.es('blockN', {'n': _at.block + 1})),
            onChanged: (text) => _editor.change(
              (draft) => draft.withBlock(
                _at.block,
                (block) => block.copyWith(name: block.name.copyWith(text: text)),
              ),
            ),
          ),
        ],
        if (lifts.isNotEmpty) ...[
          SectionLabel(s.es('afterBlock'), top: Space.x5),
          Text(s.es('afterBlockHelp'), style: type.label.copyWith(color: t.fgDim)),
          const SizedBox(height: Space.x2),
          for (final lift in lifts) _RaiseRow(editor: _editor, block: _at.block, lift: lift),
        ],
      ],
    );
  }
}

/// How much the max of a lift is raised after a block, when the lifter agrees.
class _RaiseRow extends StatelessWidget {
  const _RaiseRow({required this.editor, required this.block, required this.lift});

  final PlanEditor editor;
  final int block;
  final LiftForm lift;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = context.type;
    final unit = context.app.unit;
    final review = editor.draft!.blocks[block].review;
    final now = review.where((one) => one.lift == lift.id).firstOrNull?.add;
    void set(double value) => editor.change(
      (draft) => draft.withBlock(
        block,
        (block) => block.copyWith(
          review: [
            for (final own in draft.base.lifts)
              if (own.id == lift.id) ...[
                if (value > 0)
                  ReviewForm(
                    lift: lift.id,
                    add: Weight(value: value, unit: now?.unit ?? unit),
                  ),
              ] else
                ...block.review.where((one) => one.lift == own.id),
          ],
        ),
      ),
    );
    final step = isKg(now?.unit ?? unit) ? 2.5 : 5.0;
    final value = now?.value ?? 0;
    return SizedBox(
      height: Targets.gym,
      child: Row(
        children: [
          Expanded(
            child: Text(
              liftName(lift.name.text),
              style: type.body.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          SmallStepper(
            value: value == 0 ? '—' : '+${number(value)}',
            unit: value == 0 ? null : unitText(now?.unit ?? unit),
            minusLabel: s.t('less'),
            plusLabel: s.t('more'),
            onMinus: value > 0 ? () => set((value - step).clamp(0, 1000)) : null,
            onPlus: () => set(value + step),
          ),
        ],
      ),
    );
  }
}
