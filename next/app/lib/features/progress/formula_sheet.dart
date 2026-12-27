/// The seven formulas of 1.6 for a one-rep max: what each is like in plain words, and what
/// it would say about this lift now.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'progress_strings.dart';
import 'progress_widgets.dart';

const _formulas = <Formula>[
  FormulaEpley(),
  FormulaBrzycki(),
  FormulaLanders(),
  FormulaLombardi(),
  FormulaMayhew(),
  FormulaOconner(),
  FormulaWathan(),
];

/// [exercise]: the lift whose estimate is shown beside each formula.
Future<void> showFormulas(BuildContext context, {String? exercise}) {
  final w = ProgressStrings(context.appRead.s);
  return showFittinSheet<void>(
    context,
    title: w.formulaTitle,
    eyebrow: w.formula,
    builder: (_) => FormulaList(exercise: exercise),
  );
}

class FormulaList extends StatefulWidget {
  const FormulaList({super.key, this.exercise});

  final String? exercise;

  @override
  State<FormulaList> createState() => _FormulaListState();
}

class _FormulaListState extends State<FormulaList> {
  List<FormulaEstimate> _estimates = const [];

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final exercise = widget.exercise;
    if (exercise == null) return;
    final app = context.appRead;
    final page = await app.attempt(() => app.core.exerciseProgress(exercise));
    if (mounted && page != null) setState(() => _estimates = page.formulas);
  }

  Future<void> _choose(Formula formula) async {
    final app = context.appRead;
    final settings = await app.attempt(() => app.core.setFormula(formula));
    if (settings == null) return;
    // Every estimate of the app follows: Today, the records, the workouts.
    await app.refreshHome();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final chosen = context.app.settings?.formula ?? const FormulaEpley();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(w.formulaBody, style: type.label.copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(height: Space.x4),
          RowsCard(
            children: [
              for (final formula in _formulas)
                Semantics(
                  selected: formula == chosen,
                  child: ListRow(
                    key: Key('formula-${w.formulaName(formula)}'),
                    leading: Icon(
                      formula == chosen ? Icons.check_circle_rounded : Icons.circle_outlined,
                      size: 22,
                      color: formula == chosen ? t.accent : t.fgFaint,
                    ),
                    title: w.formulaName(formula),
                    sub: w.formulaHelp(formula),
                    subLines: 2,
                    trailing: switch (_estimates.where((one) => one.formula == formula)) {
                      Iterable(isEmpty: true) => null,
                      final found => BigNum(
                        estimateNumber(found.first.e1rm),
                        unit: unitText(found.first.e1rm.unit),
                        size: NumSize.inline,
                      ),
                    },
                    onTap: () => _choose(formula),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
