/// "Why this weight": the suggestion and its sentence, what the lifter aims at or did,
/// and how to load it.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import 'common.dart';

/// For a set of a planned day (Today), or of a workout ([set] then has the aim and what
/// was done).
Future<void> showWhy(
  BuildContext context, {
  required String exercise,
  required String setLabel,
  PlannedSet? planned,
  SetView? set,
}) {
  final s = context.appRead.s;
  final load = planned?.target is TargetLoad ? (planned!.target as TargetLoad).value : null;
  final aim = set?.aimWeight;
  final done = set?.done?.weight;
  final shown = done ?? aim ?? load?.weight;
  return showSheet<void>(
    context,
    title: shown == null ? s.t('whyWeight') : s.t('whyTitle', {'w': weightText(shown)}),
    builder: (context) => SingleChildScrollView(
      child: _WhyBody(exercise: exercise, setLabel: setLabel, planned: planned, set: set),
    ),
  );
}

class _WhyBody extends StatelessWidget {
  const _WhyBody({
    required this.exercise,
    required this.setLabel,
    required this.planned,
    required this.set,
  });

  final String exercise;
  final String setLabel;
  final PlannedSet? planned;
  final SetView? set;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final target = planned?.target;
    final load = target is TargetLoad ? target.value : null;
    final set = this.set;
    final aim = set?.aimWeight;
    final done = set?.done;
    final aimDiffers = aim != null && (load == null || !sameWeight(aim, load.weight));
    final String aimWhy;
    if (set?.backOff != null) {
      aimWhy = s.t('aimByTop');
    } else {
      aimWhy = s.t('aimByYou');
    }
    // What to load: what was done, else the aim, else the suggestion.
    final plates = done != null
        ? (done.weight != null && aim != null && sameWeight(done.weight!, aim) ? set!.plates : null)
        : aim != null
        ? set!.plates
        : load?.plates;
    final total = done?.weight ?? aim ?? load?.weight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Muted('$exercise · $setLabel'),
        _Row(
          label: s.t('suggestion'),
          value: load == null ? null : weightText(load.weight),
          text: load == null
              ? (set != null && set.planned == null ? s.t('whyAdded') : targetHint(s, target))
              : whyText(s, load),
        ),
        if (set?.backOff != null)
          _Row(label: '', text: s.t('backOffOf', {'pct': percent(set!.backOff!)})),
        if (aimDiffers && done == null)
          _Row(label: s.t('yourAim'), value: weightText(aim), text: aimWhy),
        if (done != null)
          _Row(
            label: s.t('doneLbl'),
            value: doneText(s, done, timed: isTimed(set!)),
          ),
        if (plates != null && total != null) ...[
          const SizedBox(height: 14),
          Text(
            s.t('loadIt', {'w': weightText(total)}),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          PlatesFigure(plates: plates, total: total),
        ] else if (total != null && set != null && set.plates == null && aim != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(s.t('notLoadable'), style: TextStyle(color: p.fgDim, fontSize: 14)),
          ),
        const SizedBox(height: 12),
        Muted(s.t('sugNeverChanges')),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, this.value, this.text});

  final String label;
  final String? value;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.borderSubtle)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                label,
                style: TextStyle(fontSize: 13, color: p.fgDim, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (value != null)
                  Text(
                    value!,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontFeatures: tabular,
                    ),
                  ),
                if (text != null)
                  Text(
                    text!,
                    style: const TextStyle(fontSize: 15, height: 1.35, fontFeatures: tabular),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
