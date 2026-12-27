/// What belongs to a set besides weight, reps and RPE: the drops that followed it and what
/// the lifter saw in it. Two rows that say what is there, each with its own sheet; the
/// session and the correction of a finished workout share them.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../app/strings.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'set_sheets.dart';
import 'set_strings.dart';
import 'set_words.dart';

const nothingObserved = Observed(setup: '');

/// The most drops the core keeps after a set.
const _mostDrops = 20;

String dropText(DropSet drop) => shortDone(DoneSet(weight: drop.weight, reps: drop.reps));

/// "80 × 8 · 60 × 10".
String dropsText(List<DropSet> drops) => drops.map(dropText).join(' · ');

String _outcomeWord(Strings s, Outcome outcome) => s.ss(switch (outcome) {
  OutcomeFailed() => 'sawFailed',
  OutcomeAssisted() => 'sawHelped',
  OutcomePartial() => 'sawPartial',
  _ => 'sawMissed',
});

/// "Failed · below your standard · 2 left", or empty.
String observedText(Strings s, Observed seen) => [
  if (seen.outcome case final outcome?) _outcomeWord(s, outcome),
  if (seen.standardMet case final met?) s.ss(met ? 'sawStandardMet' : 'sawStandardNot'),
  if (seen.left case final left?) s.ss('sawLeftOf', {'n': left}),
  if (seen.setup.isNotEmpty) seen.setup,
].join(' · ');

/// The two rows for a set that is done.
class SetDetailRows extends StatelessWidget {
  const SetDetailRows({
    super.key,
    required this.drops,
    required this.observed,
    required this.onDrops,
    required this.onObserved,
    this.more,
  });

  /// A row after the two: the video of the set.
  final Widget? more;

  final List<DropSet> drops;
  final Observed observed;
  final VoidCallback onDrops;
  final VoidCallback onObserved;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final seen = observedText(s, observed);
    return RowGroup(
      children: [
        SettingsRow(
          key: const Key('set-drops'),
          icon: Icons.south_east_rounded,
          label: s.ss('dropsTitle'),
          sub: drops.isEmpty ? s.ss('dropsSub') : dropsText(drops),
          onTap: onDrops,
        ),
        SettingsRow(
          key: const Key('set-saw'),
          icon: Icons.visibility_outlined,
          label: s.ss('sawTitle'),
          sub: seen.isEmpty ? s.ss('sawSub') : seen,
          onTap: onObserved,
        ),
        ?more,
      ],
    );
  }
}

// ---- Drops ----

/// The drops after [set], as they should be; null when closed without saving.
Future<List<DropSet>?> showDrops(
  BuildContext context, {
  required String line,
  required SetView set,
  List<DropSet>? now,
}) => showFittinSheet<List<DropSet>>(
  context,
  title: context.appRead.s.ss('dropsTitle'),
  eyebrow: line,
  builder: (sheet) => SingleChildScrollView(
    child: _Drops(line: line, set: set, now: now ?? set.drops),
  ),
);

class _Drops extends StatefulWidget {
  const _Drops({required this.line, required this.set, required this.now});

  final String line;
  final SetView set;
  final List<DropSet> now;

  @override
  State<_Drops> createState() => _DropsState();
}

class _DropsState extends State<_Drops> {
  late List<DropSet> drops = [...widget.now];

  /// Without a weight the drops have none either, and only the reps are asked for.
  bool get weighted => widget.set.done?.weight != null;

  Future<Weight?> _askWeight(Weight? now) async {
    final unit = now?.unit ?? widget.set.done?.weight?.unit ?? context.appRead.unit;
    final typed = await showWeightPad(
      context,
      title: context.appRead.s.t('padWeight'),
      eyebrow: widget.line,
      value: now?.value,
      unit: unitText(unit),
    );
    if (typed == null || typed.value < 0) return null;
    return Weight(
      value: typed.value,
      unit: typed.unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg(),
    );
  }

  Future<int?> _askReps(int? now) async {
    final s = context.appRead.s;
    final typed = await showRepsPad(
      context,
      title: s.t('padReps'),
      eyebrow: widget.line,
      value: now?.toDouble(),
      unit: s.t('repsUnit'),
    );
    return typed == null || typed < 1 ? null : typed.round();
  }

  Future<void> _add() async {
    final weight = weighted ? await _askWeight(null) : null;
    if (!mounted || weighted && weight == null) return;
    final reps = await _askReps(null);
    if (!mounted || reps == null) return;
    setState(() => drops.add(DropSet(weight: weight, reps: reps)));
  }

  Future<void> _change(int i, {required bool weight}) async {
    final old = drops[i];
    final DropSet? next;
    if (weight) {
      final typed = await _askWeight(old.weight);
      next = typed == null ? null : DropSet(weight: typed, reps: old.reps);
    } else {
      final typed = await _askReps(old.reps);
      next = typed == null ? null : DropSet(weight: old.weight, reps: typed);
    }
    if (next != null && mounted) setState(() => drops[i] = next!);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final planned = widget.set.planned?.drops ?? const <DropSet>[];
    Widget number(Key key, String text, String label, VoidCallback onTap) => Pressable(
      key: key,
      onTap: onTap,
      haptic: Haptic.selection,
      semanticLabel: '$label, $text',
      excludeChildSemantics: true,
      child: Container(
        height: Targets.gym,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: t.border, width: hairline(context)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, style: type.numInline),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.ss('dropsHelp'), style: type.label.copyWith(color: t.fgMuted)),
        const SizedBox(height: Space.x4),
        for (final (i, drop) in drops.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x2),
            child: Row(
              children: [
                if (weighted || drop.weight != null) ...[
                  Expanded(
                    flex: 3,
                    child: number(
                      Key('drop-weight-$i'),
                      drop.weight == null ? '—' : weightText(drop.weight!),
                      s.t('padWeight'),
                      () => _change(i, weight: true),
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                ],
                Expanded(
                  flex: 2,
                  child: number(
                    Key('drop-reps-$i'),
                    '× ${drop.reps}',
                    s.t('padReps'),
                    () => _change(i, weight: false),
                  ),
                ),
                GlassIconButton(
                  key: Key('drop-remove-$i'),
                  icon: Icons.close_rounded,
                  tooltip: s.ss('dropRemove', {'i': i + 1}),
                  onPressed: () => setState(() => drops.removeAt(i)),
                ),
              ],
            ),
          ),
        if (drops.isEmpty && planned.isNotEmpty) ...[
          SecondaryButton(
            key: const Key('drops-planned'),
            icon: Icons.check_rounded,
            label: s.ss('dropsPlanned', {'what': dropsText(planned)}),
            onPressed: () => setState(() => drops = [...planned]),
          ),
          const SizedBox(height: Space.x2),
        ],
        if (drops.length < _mostDrops)
          SecondaryButton(
            key: const Key('drop-add'),
            icon: Icons.add_rounded,
            label: s.ss('dropAdd'),
            onPressed: _add,
          ),
        const SizedBox(height: Space.x5),
        PrimaryButton(
          key: const Key('drops-save'),
          label: s.t('done'),
          onPressed: () => Navigator.of(context).pop(drops),
        ),
      ],
    );
  }
}

// ---- What the lifter saw ----

/// What the lifter saw in a set; null when closed without saving.
Future<Observed?> showObserved(
  BuildContext context, {
  required String line,
  required Observed now,
}) => showFittinSheet<Observed>(
  context,
  title: context.appRead.s.ss('sawTitle'),
  eyebrow: line,
  builder: (sheet) => SingleChildScrollView(child: _Saw(now: now)),
);

class _Saw extends StatefulWidget {
  const _Saw({required this.now});

  final Observed now;

  @override
  State<_Saw> createState() => _SawState();
}

class _SawState extends State<_Saw> {
  late Observed seen = widget.now;
  late final setup = TextEditingController(text: widget.now.setup);

  @override
  void dispose() {
    setup.dispose();
    super.dispose();
  }

  void _save() {
    // The core counts code points, the field what looks like one letter.
    final text = String.fromCharCodes(setup.text.trim().runes.take(80));
    Navigator.of(context).pop(seen.copyWith(setup: text));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final outcome = seen.outcome, met = seen.standardMet, left = seen.left;
    // A second tap on a choice takes it away: everything may be left open.
    Widget outcomeChip(String key, Outcome value) => FittinChip(
      key: Key('saw-$key'),
      label: _outcomeWord(s, value),
      selected: outcome == value,
      onTap: () =>
          setState(() => seen = seen.copyWith(outcome: () => outcome == value ? null : value)),
    );
    Widget metChip(String key, String label, bool value) => FittinChip(
      key: Key('saw-$key'),
      label: s.ss(label),
      selected: met == value,
      onTap: () =>
          setState(() => seen = seen.copyWith(standardMet: () => met == value ? null : value)),
    );
    Widget chips(List<Widget> children) =>
        Wrap(spacing: Space.x2, runSpacing: Space.x1, children: children);
    Widget head(String key) => Padding(
      padding: const EdgeInsets.only(top: Space.x4, bottom: Space.x1),
      child: Eyebrow(s.ss(key)),
    );
    final effect = met == false || outcome != null && outcome != const OutcomeMissed()
        ? 'sawNoMax'
        : outcome != null
        ? 'sawCountsMissed'
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Eyebrow(s.ss('sawOutcome')),
        const SizedBox(height: Space.x1),
        chips([
          outcomeChip('missed', const OutcomeMissed()),
          outcomeChip('failed', const OutcomeFailed()),
          outcomeChip('helped', const OutcomeAssisted()),
          outcomeChip('partial', const OutcomePartial()),
        ]),
        head('sawStandard'),
        chips([metChip('met', 'sawYes', true), metChip('not-met', 'sawNo', false)]),
        head('sawLeft'),
        chips([
          for (final n in {0, 1, 2, 3, 4, 5, ?left})
            FittinChip(
              key: Key('saw-left-$n'),
              label: '$n',
              number: true,
              selected: left == n,
              onTap: () => setState(() => seen = seen.copyWith(left: () => left == n ? null : n)),
            ),
        ]),
        head('sawSetup'),
        const SizedBox(height: Space.x1),
        TextField(
          key: const Key('saw-setup'),
          controller: setup,
          maxLength: 80,
          style: type.body,
          decoration: InputDecoration(hintText: s.ss('sawSetupHint')),
        ),
        if (effect != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: Text(
              s.ss(effect),
              key: const Key('saw-effect'),
              style: type.label.copyWith(color: t.fgDim),
            ),
          ),
        const SizedBox(height: Space.x5),
        PrimaryButton(key: const Key('saw-save'), label: s.t('done'), onPressed: _save),
      ],
    );
  }
}
