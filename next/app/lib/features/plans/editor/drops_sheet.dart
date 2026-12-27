/// What follows a set without a rest: more reps with less weight, once or several times.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../../../widgets/set_sheets.dart' show showRepsPad, showWeightPad;
import '../plan_words.dart';
import '../plans_strings.dart';
import '../plans_widgets.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'plan_draft.dart';

/// Every change goes to [onChanged] at once.
Future<void> showDropsSheet(
  BuildContext context, {
  required GroupForm group,
  required ValueChanged<List<DropForm>> onChanged,
}) {
  final s = context.appRead.s;
  return showFittinSheet<void>(
    context,
    title: s.es('drops'),
    eyebrow: s.es('dropsEyebrow', {'sets': '${group.sets} × ${repsForm(s, group.reps)}'}),
    builder: (sheet) => _Drops(group: group, onChanged: onChanged),
  );
}

/// One more drop: like the last one, or as many reps as the set with a quarter less weight.
List<DropForm> withDrop(GroupForm group, List<DropForm> drops) => [
  ...drops,
  drops.lastOrNull ??
      DropForm(
        reps: switch (group.reps) {
          RepsFixed(:final reps) => reps,
          RepsRange(:final max) => max,
          RepsAmrap(:final min) => min,
          _ => 8,
        },
        load: const DropLoadFormLess(percent: 25),
      ),
];

class _Drops extends StatefulWidget {
  const _Drops({required this.group, required this.onChanged});

  final GroupForm group;
  final ValueChanged<List<DropForm>> onChanged;

  @override
  State<_Drops> createState() => _DropsState();
}

class _DropsState extends State<_Drops> {
  late List<DropForm> _drops = widget.group.drops.isEmpty
      ? withDrop(widget.group, const [])
      : widget.group.drops;

  @override
  void initState() {
    super.initState();
    // Who opens this wants a drop: the first one is there at once.
    if (widget.group.drops.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onChanged(_drops));
    }
  }

  void _set(List<DropForm> drops) {
    setState(() => _drops = drops);
    widget.onChanged(drops);
  }

  Future<void> _reps(int at) async {
    final s = context.appRead.s;
    final reps = await showRepsPad(
      context,
      title: s.es('reps'),
      eyebrow: s.es('drops'),
      value: _drops[at].reps.toDouble(),
      unit: s.t('reps'),
    );
    if (reps == null || reps < 1 || !mounted) return;
    _set(replaced(_drops, at, _drops[at].copyWith(reps: reps.toInt())));
  }

  Future<void> _load(int at) async {
    final s = context.appRead.s;
    final DropLoadForm load;
    switch (_drops[at].load) {
      case DropLoadFormFixed(:final weight):
        final typed = await showWeightPad(
          context,
          title: s.es('weight'),
          eyebrow: s.es('drops'),
          value: weight.value,
          unit: unitText(weight.unit),
        );
        if (typed == null) return;
        load = DropLoadFormFixed(
          weight: Weight(value: typed.value, unit: weight.unit),
        );
      case final before:
        final percent = await showRepsPad(
          context,
          title: s.es('dropLess'),
          eyebrow: s.es('drops'),
          value: before is DropLoadFormLess ? before.percent : null,
          unit: '%',
          quick: [
            for (final p in const [10.0, 20.0, 25.0, 30.0, 50.0]) (number1(p), p),
          ],
        );
        if (percent == null) return;
        load = DropLoadFormLess(percent: percent);
    }
    if (mounted) _set(replaced(_drops, at, _drops[at].copyWith(load: load)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, drop) in _drops.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x2),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 28,
                      child: Text('${i + 1}', style: type.numInline.copyWith(color: t.fgMuted)),
                    ),
                  ),
                  Expanded(
                    child: NumberCell(
                      key: Key('drop-reps-$i'),
                      value: '${drop.reps}',
                      unit: s.t('reps'),
                      label: s.es('reps'),
                      onTap: () => _reps(i),
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: NumberCell(
                      key: Key('drop-load-$i'),
                      value: dropLoadText(drop.load),
                      label: s.es(drop.load is DropLoadFormLess ? 'dropLess' : 'weight'),
                      onTap: () => _load(i),
                    ),
                  ),
                  IconButton(
                    key: Key('drop-remove-$i'),
                    icon: Icon(Icons.close_rounded, size: 20, color: t.fgMuted),
                    tooltip: s.es('dropRemove'),
                    constraints: const BoxConstraints.tightFor(
                      width: Targets.min,
                      height: Targets.min,
                    ),
                    onPressed: () => _set(without(_drops, i)),
                  ),
                ],
              ),
            ),
          TextAction(
            key: const Key('drop-add'),
            icon: Icons.add_rounded,
            label: s.es('dropAdd'),
            onPressed: () => _set(withDrop(widget.group, _drops)),
          ),
          const SizedBox(height: Space.x2),
          Text(s.es('dropsText'), style: type.label.copyWith(color: t.fgMuted)),
        ],
      ),
    );
  }
}
