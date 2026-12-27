/// Where an estimated max comes from: the set, the sum that was made with it, and what it is
/// compared with (DESIGN.md: always explain a number).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'formula_sheet.dart';
import 'progress_strings.dart';
import 'progress_widgets.dart';

Future<void> showEstimate(BuildContext context, LiftProgress lift) {
  final estimate = lift.estimate;
  if (estimate == null) return Future.value();
  final w = ProgressStrings(context.appRead.s);
  final page = context;
  return showFittinSheet<void>(
    context,
    eyebrow: '${lift.exercise.name} · ${w.e1rmNow}',
    title: w.whyTitle,
    builder: (context) => _EstimateBody(
      estimate: estimate,
      onWorkout: (workout) {
        Navigator.of(context).pop();
        openWorkout(page, workout);
      },
      onFormula: () {
        Navigator.of(context).pop();
        showFormulas(page, exercise: lift.exercise.id);
      },
    ),
  );
}

/// "3 reps at RPE 9 are 89.2% of your max (RPE chart). 150 kg ÷ 89.2% = 168.2 kg."
String howText(ProgressStrings w, StrengthPoint point) {
  final lifted = point.set.done.weight;
  final weight = lifted == null ? '—' : weightText(lifted);
  final max = weight1Text(point.e1rm);
  return switch (point.by) {
    EstimatedByChart(:final reps, :final rpe, :final share) => w.whyChart(
      reps,
      number(rpe),
      percent(share),
      weight,
      max,
    ),
    EstimatedByFormula(:final formula, :final reps) => w.whyFormula(
      reps,
      w.formulaName(formula),
      weight,
      max,
    ),
    _ => w.whySingle(weight),
  };
}

class _EstimateBody extends StatelessWidget {
  const _EstimateBody({required this.estimate, required this.onWorkout, required this.onFormula});

  final CurrentEstimate estimate;
  final ValueChanged<String> onWorkout;
  final VoidCallback onFormula;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final best = estimate.best, before = estimate.before;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigNum(estimateNumber(best.e1rm), unit: unitText(best.e1rm.unit)),
          const SizedBox(height: Space.x1),
          Text(
            '${w.bestOfN(estimate.sessions)}, '
            '${estimate.recent ? w.in30 : w.asOf(w.dayOf(best.set.at))}',
            style: type.label.copyWith(color: t.fgMuted),
          ),
          const SizedBox(height: Space.x4),
          Text(howText(w, best), style: type.body.copyWith(color: t.fgDim)),
          const SizedBox(height: Space.x5),
          RowsCard(
            children: [
              ListRow(
                key: const Key('estimate-set'),
                leading: DayBlock(best.set.at),
                title: w.done(best.set.done),
                sub: w.openWorkout,
                chevron: true,
                onTap: () => onWorkout(best.set.workout),
              ),
              ListRow(
                title: w.monthBefore,
                sub: before == null
                    ? w.noneBefore
                    : w.from(w.done(before.set.done), w.dayOf(before.set.at)),
                trailing: before == null
                    ? null
                    : BigNum(
                        estimateNumber(before.e1rm),
                        unit: unitText(before.e1rm.unit),
                        size: NumSize.inline,
                      ),
                chevron: before != null,
                onTap: before == null ? null : () => onWorkout(before.set.workout),
              ),
              ListRow(
                key: const Key('estimate-formula'),
                title: w.formula,
                sub: w.formulaName(context.app.settings?.formula ?? const FormulaEpley()),
                chevron: true,
                onTap: onFormula,
              ),
            ],
          ),
          HelpText(w.rounded),
        ],
      ),
    );
  }
}
