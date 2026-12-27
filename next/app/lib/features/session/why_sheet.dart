/// "Why this weight": what the program suggests and how it got there, what the lifter aims
/// at or did instead, and how to load it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plates_sheet.dart';

/// For a set of a planned day (Today, a program page), or of a workout ([set] then has the
/// aim and what was done).
Future<void> showWhy(
  BuildContext context, {
  required String exercise,
  required String setLabel,
  PlannedSet? planned,
  SetView? set,
}) {
  final s = context.appRead.s;
  final load = planned?.target is TargetLoad ? (planned!.target as TargetLoad).value : null;
  final shown = set?.done?.weight ?? set?.aimWeight ?? load?.weight;
  return showFittinSheet<void>(
    context,
    title: shown == null ? s.t('whyWeight') : s.t('whyTitle', {'w': weightText(shown)}),
    eyebrow: '$exercise · $setLabel',
    builder: (context) => SingleChildScrollView(
      child: _WhyBody(planned: planned, set: set),
    ),
  );
}

class _WhyBody extends StatelessWidget {
  const _WhyBody({required this.planned, required this.set});

  final PlannedSet? planned;
  final SetView? set;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final target = planned?.target;
    final load = target is TargetLoad ? target.value : null;
    final set = this.set;
    final aim = set?.aimWeight;
    final done = set?.done;
    // The top set as it was lifted and rated says more than what was planned.
    final from = done == null ? set?.aimFrom : null;
    final aimDiffers =
        aim != null &&
        (load == null || !sameWeight(aim, load.weight) || from != null && from.why != load.why);
    // What to load: what was done, else the aim, else the suggestion.
    final plates = done != null
        ? (done.weight != null && aim != null && sameWeight(done.weight!, aim) ? set!.plates : null)
        : aim != null
        ? set!.plates
        : load?.plates;
    final total = done?.weight ?? aim ?? load?.weight;
    final rows = [
      _Row(
        label: s.t('suggestion'),
        value: load == null ? null : weightText(load.weight),
        text: load == null
            ? (set != null && set.planned == null ? s.t('whyAdded') : targetHint(s, target))
            : whyText(s, load),
        more: set?.backOff == null || from != null
            ? null
            : s.t('backOffOf', {'pct': percent(set!.backOff!)}),
      ),
      if (aimDiffers && done == null)
        _Row(
          label: s.t('yourAim'),
          value: weightText(aim),
          text: from == null ? s.t('aimByYou') : whyText(s, from),
          more: from == null ? null : s.t('aimByTop'),
        ),
      if (done != null)
        _Row(
          label: s.t('doneLbl'),
          value: doneText(s, done, timed: isTimed(set!)),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          padding: const EdgeInsets.symmetric(horizontal: Space.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Container(height: hairline(context), color: t.divider),
                rows[i],
              ],
            ],
          ),
        ),
        if (plates != null && total != null) ...[
          SectionLabel(s.t('loadIt', {'w': weightText(total)}), top: Space.x5),
          LoadedPlates(plates: plates, total: total),
          if (set?.plateChanges case final changes?)
            PlateChangeLine(plates: plates, changes: changes),
        ] else if (total != null && set != null && set.plates == null && load?.plates != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.x4),
            child: Text(s.t('notLoadable'), style: type.body.copyWith(color: t.fgDim)),
          ),
        const SizedBox(height: Space.x5),
        Text(s.t('sugNeverChanges'), style: type.label.copyWith(color: t.fgMuted)),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, this.value, this.text, this.more});

  final String label;
  final String? value;
  final String? text;
  final String? more;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(label),
          if (value != null) ...[
            const SizedBox(height: Space.x1),
            Text(value!, style: type.numStat.copyWith(fontSize: 24, height: 1.2)),
          ],
          for (final line in [?text, ?more])
            if (line.isNotEmpty) ...[
              const SizedBox(height: Space.x1),
              Text(line, style: type.body.copyWith(color: t.fgDim)),
            ],
        ],
      ),
    );
  }
}
