/// A change the assistant proposes: before and after, why, and what else moves. It is the
/// one card with a primary action in a conversation. Decided, it folds to one line.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_controller.dart';
import 'agent_strings.dart';

class ProposalCard extends StatefulWidget {
  const ProposalCard({super.key, required this.proposal, required this.agent});

  final AgentProposal proposal;
  final AgentController agent;

  @override
  State<ProposalCard> createState() => _ProposalCardState();
}

class _ProposalCardState extends State<ProposalCard> {
  /// Rows shown before "Show 5 more".
  static const _few = 5;
  bool _all = false;
  bool? _deciding;

  Future<void> _decide(bool confirm) async {
    if (_deciding != null) return;
    setState(() => _deciding = confirm);
    await widget.agent.decide(widget.proposal.id, confirm: confirm);
    if (mounted) setState(() => _deciding = null);
  }

  /// Side by side, or one above the other where large text leaves no room for both.
  Widget _buttons(AgentStrings w) => LayoutBuilder(
    builder: (context, box) {
      final beside = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 230;
      final no = SecondaryButton(
        key: const Key('proposal-no'),
        label: w.decline,
        expand: !beside,
        onPressed: _deciding == null ? () => _decide(false) : null,
      );
      final yes = PrimaryButton(
        key: const Key('proposal-yes'),
        label: w.confirm,
        icon: Icons.check_rounded,
        loading: _deciding ?? false,
        onPressed: _deciding == null ? () => _decide(true) : null,
      );
      return beside
          ? Row(
              children: [
                no,
                const SizedBox(width: Space.x3),
                Expanded(child: yes),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                yes,
                const SizedBox(height: Space.x2),
                no,
              ],
            );
    },
  );

  @override
  Widget build(BuildContext context) {
    final proposal = widget.proposal;
    if (proposal.state is! ProposalStateWaiting) {
      return DecidedLine(proposal: proposal, agent: widget.agent);
    }
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    // Colours are looked at, not read.
    final colors = [
      for (final row in proposal.rows)
        if (row.label is ChangeLabelColor) row,
    ];
    final rows = [
      for (final row in proposal.rows)
        if (row.label is! ChangeLabelColor) row,
    ];
    final shown = _all || rows.length <= _few + 1 ? rows : rows.take(_few).toList();
    // One number that becomes another is the hero of its card.
    final single = rows.length == 1 ? rows.single : null;
    final hero = single?.before is ChangeValueWeight? && single?.after is ChangeValueWeight;
    final title = proposal.subject.isEmpty ? w.kind(proposal.kind) : proposal.subject;
    return FittinCard(
      key: Key('proposal-${proposal.id}'),
      selected: true,
      glow: true,
      padding: const EdgeInsets.all(Space.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: Space.x2),
              Flexible(
                child: Eyebrow(
                  proposal.subject.isEmpty
                      ? w.proposal
                      : '${w.proposal} · ${hero ? w.label(single!.label) : w.kind(proposal.kind)}',
                  color: t.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x2),
          Text(title, style: type.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: Space.x4),
          if (hero)
            _HeroChange(row: single!)
          else
            for (final (i, row) in shown.indexed) ...[
              if (i > 0) const _Line(),
              ChangeRowView(row: row, bare: proposal.kind is AgentChangePreference),
            ],
          if (shown.length < rows.length)
            Align(
              alignment: Alignment.centerLeft,
              child: TextAction(
                label: w.moreRows(rows.length - shown.length),
                onPressed: () => setState(() => _all = true),
              ),
            ),
          if (colors.isNotEmpty) ...[
            if (rows.isNotEmpty) const _Line(),
            const SizedBox(height: Space.x4),
            _Colors(rows: colors),
          ],
          if (proposal.why.isNotEmpty) ...[
            const SizedBox(height: Space.x4),
            Text(
              proposal.why,
              style: type.body.copyWith(color: t.fgDim, fontFeatures: tabular),
            ),
          ],
          if (proposal.effects.isNotEmpty) ...[
            const SizedBox(height: Space.x4),
            _Effects(effects: proposal.effects),
          ],
          if (proposal.copy case final copy?) ...[
            const SizedBox(height: Space.x4),
            _CopyNote(w.copy(copy)),
          ],
          const SizedBox(height: Space.x5),
          _buttons(w),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) =>
      Container(height: hairline(context), color: context.tokens.borderSubtle);
}

/// "122.5 → 115 kg", as large as the number of a stat card.
class _HeroChange extends StatelessWidget {
  const _HeroChange({required this.row});

  final ChangeRow row;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final before = row.before as ChangeValueWeight?;
    final after = (row.after! as ChangeValueWeight).value;
    return Semantics(
      label: [if (row.before != null) w.value(row.before!), w.value(row.after!)].join(' → '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (before != null) ...[
              BigNum(
                number(before.value.value),
                unit: before.value.unit == after.unit ? null : unitText(before.value.unit),
                color: t.fgMuted,
                fit: false,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.x3),
                child: Icon(Icons.arrow_forward_rounded, size: 22, color: t.fgMuted),
              ),
            ],
            BigNum(number(after.value), unit: unitText(after.unit), fit: false),
          ],
        ),
      ),
    );
  }
}

/// One thing that changes: what, and under it before → after.
class ChangeRowView extends StatelessWidget {
  const ChangeRowView({super.key, required this.row, this.bare = false});

  final ChangeRow row;

  /// Only the words, for a sentence.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final before = row.before == null ? null : w.value(row.before!);
    final after = row.after == null ? null : w.value(row.after!);
    if (bare) {
      return Text('“${after ?? before ?? ''}”', style: type.body.copyWith(color: t.fg));
    }
    final text = type.body.copyWith(fontFeatures: tabular);
    final gone = text.copyWith(
      color: t.fgMuted,
      decoration: after == null ? TextDecoration.lineThrough : null,
      decorationColor: t.fgMuted,
    );
    final now = text.copyWith(color: t.fg, fontWeight: FontWeight.w600);
    // A day of a plan has a line for each exercise: what goes stands above what comes.
    final tall = '$before$after'.contains('\n');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(w.label(row.label), style: type.label.copyWith(color: t.fgMuted)),
          const SizedBox(height: 2),
          if (tall) ...[
            if (before != null)
              Text(before, style: gone.copyWith(decoration: TextDecoration.lineThrough)),
            if (before != null && after != null) const SizedBox(height: Space.x1),
            if (after != null) Text(after, style: text.copyWith(color: t.fg)),
          ] else
            Text.rich(
              TextSpan(
                children: [
                  if (before != null) TextSpan(text: before, style: gone),
                  if (before != null && after != null)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.arrow_forward_rounded, size: 16, color: t.fgMuted),
                      ),
                    ),
                  if (after != null) TextSpan(text: after, style: now),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The colours of a palette that are new; one that changes shows its old colour on the
/// left half.
class _Colors extends StatelessWidget {
  const _Colors({required this.rows});

  final List<ChangeRow> rows;

  static const _disc = 40.0;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    Color? of(ChangeValue? value) => value is ChangeValueColor ? parseHexColor(value.value) : null;
    return LayoutBuilder(
      builder: (context, box) {
        final across = (box.maxWidth / 76).floor().clamp(3, 6);
        final width = (box.maxWidth - Space.x2 * (across - 1)) / across;
        return Wrap(
          spacing: Space.x2,
          runSpacing: Space.x3,
          children: [
            for (final row in rows)
              Semantics(
                label: [
                  w.label(row.label),
                  if (row.before != null) w.value(row.before!),
                  if (row.after != null) w.value(row.after!),
                ].join(', '),
                excludeSemantics: true,
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Container(
                        width: _disc,
                        height: _disc,
                        clipBehavior: Clip.antiAlias,
                        foregroundDecoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: t.border, width: hairline(context)),
                        ),
                        decoration: const BoxDecoration(shape: BoxShape.circle),
                        child: Row(
                          children: [
                            for (final color in [?of(row.before), ?of(row.after)])
                              Expanded(
                                child: ColoredBox(color: color, child: const SizedBox.expand()),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        w.label(row.label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// What the program does differently because of it: the words of the correction sheet.
class _Effects extends StatelessWidget {
  const _Effects({required this.effects});

  final List<Difference> effects;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return Container(
      padding: const EdgeInsets.all(Space.x3),
      decoration: BoxDecoration(
        color: t.warningSubtle,
        borderRadius: BorderRadius.circular(Radii.inner),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.call_split_rounded, size: 20, color: t.warning),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AgentStrings(s).alsoChanges, style: type.label.copyWith(color: t.fg)),
                for (final effect in effects)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      differenceText(s, effect),
                      style: type.label.copyWith(
                        color: t.fgDim,
                        fontWeight: FontWeight.w400,
                        fontFeatures: tabular,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where a changed plan goes.
class _CopyNote extends StatelessWidget {
  const _CopyNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.copy_all_rounded, size: 18, color: t.fgMuted),
        const SizedBox(width: Space.x2),
        Expanded(
          child: Text(
            text,
            style: context.type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
          ),
        ),
      ],
    );
  }
}

/// A proposal that was decided: what it was and what became of it, with Undo while it can
/// be undone.
class DecidedLine extends StatefulWidget {
  const DecidedLine({super.key, required this.proposal, required this.agent, this.onUndone});

  final AgentProposal proposal;
  final AgentController agent;
  final ValueChanged<AgentProposal>? onUndone;

  @override
  State<DecidedLine> createState() => _DecidedLineState();
}

class _DecidedLineState extends State<DecidedLine> {
  bool _undoing = false;

  Future<void> _undo() async {
    final app = context.appRead;
    setState(() => _undoing = true);
    final undone = await widget.agent.undo(widget.proposal.id);
    if (!mounted) return;
    setState(() => _undoing = false);
    if (undone == null) return;
    app.say(AgentStrings(app.s).undoneToast);
    widget.onUndone?.call(undone);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = AgentStrings(s);
    final t = context.tokens;
    final type = context.type;
    final proposal = widget.proposal;
    final done = proposal.state is ProposalStateConfirmed;
    final (icon, color, state) = switch (proposal.state) {
      ProposalStateConfirmed() => (Icons.check_rounded, t.success, w.confirmed),
      ProposalStateUndone() => (Icons.undo_rounded, t.fgMuted, w.undone),
      ProposalStateOutdated() => (Icons.sync_problem_rounded, t.warning, w.outdated),
      _ => (Icons.remove_rounded, t.fgMuted, w.declined),
    };
    final what = proposal.subject.isEmpty
        ? w.kind(proposal.kind)
        : '${proposal.subject} · ${w.kind(proposal.kind)}';
    final change = changeInShort(w, proposal);
    return ConstrainedBox(
      key: Key('decided-${proposal.id}'),
      constraints: const BoxConstraints(minHeight: Targets.gym),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? t.successSubtle : t.inkFill,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  what,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: type.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: done ? t.fg : t.fgDim,
                  ),
                ),
                if (change != null || !done)
                  Text(
                    [?change, if (!done) state].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
                  ),
              ],
            ),
          ),
          if (proposal.canUndo)
            TextAction(
              key: Key('undo-${proposal.id}'),
              label: w.undo,
              onPressed: _undoing ? null : _undo,
            ),
        ],
      ),
    );
  }
}

/// "122.5 kg → 115 kg" or the sentence that is remembered.
String? changeInShort(AgentStrings w, AgentProposal proposal) {
  final rows = proposal.rows;
  // A plan, an exercise or a palette has many rows; its name says enough.
  final small = switch (proposal.kind) {
    AgentChangeWorkingWeight() ||
    AgentChangeMax() ||
    AgentChangeSkipDay() ||
    AgentChangeCorrection() ||
    AgentChangeNewWorkout() ||
    AgentChangeDeleteWorkout() ||
    AgentChangePreference() ||
    AgentChangeNewMeasurement() ||
    AgentChangeMeasurementChange() ||
    AgentChangeDeleteMeasurement() => true,
    _ => false,
  };
  if (rows.isEmpty || !small) return null;
  // The day of a measurement says less than what was measured.
  final measured = switch (proposal.kind) {
    AgentChangeNewMeasurement() ||
    AgentChangeMeasurementChange() ||
    AgentChangeDeleteMeasurement() => true,
    _ => false,
  };
  final row = measured && rows.length > 1 ? rows[1] : rows.first;
  final parts = [
    if (row.before != null) w.value(row.before!),
    if (row.after != null) w.value(row.after!),
  ];
  return parts.isEmpty ? null : parts.join(' → ');
}
