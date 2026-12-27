/// How the weight of an exercise moves, chosen from a few ways that say in words what they
/// do. Rules of the lifter's own are one tap deeper.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../plans_strings.dart';
import '../plans_widgets.dart';
import 'choice_card.dart';
import 'editor_strings.dart';
import 'editor_words.dart';

/// What was chosen: a pattern, or to write the rules.
class PatternChoice {
  const PatternChoice(PatternForm this.pattern) : ownRules = false;
  const PatternChoice.rules() : pattern = null, ownRules = true;

  final PatternForm? pattern;
  final bool ownRules;
}

Future<PatternChoice?> showPatternSheet(
  BuildContext context, {
  required String name,
  required PatternForm? now,
  required WeightUnit unit,
}) => showFittinSheet<PatternChoice>(
  context,
  title: context.appRead.s.ps('progression'),
  eyebrow: name,
  tall: true,
  builder: (_) => _PatternSheet(now: now, unit: unit),
);

class _PatternSheet extends StatefulWidget {
  const _PatternSheet({required this.now, required this.unit});

  final PatternForm? now;
  final WeightUnit unit;

  @override
  State<_PatternSheet> createState() => _PatternSheetState();
}

class _PatternSheetState extends State<_PatternSheet> {
  late PatternForm? _chosen = widget.now;

  /// Kept while the lifter looks at another way.
  late Weight _add = switch (widget.now) {
    PatternFormAddWeight(:final add) ||
    PatternFormRepsFirst(:final add) ||
    PatternFormByRpe(:final add) ||
    PatternFormSteps(:final add) => add,
    PatternFormOfMax(raise: final add?) => add,
    _ => Weight(value: isKg(widget.unit) ? 2.5 : 5, unit: widget.unit),
  };
  late StepBackForm _back = switch (widget.now) {
    PatternFormAddWeight(back: final back?) => back,
    PatternFormSteps(:final lessPercent) => StepBackForm(misses: 2, lessPercent: lessPercent),
    _ => const StepBackForm(misses: 2, lessPercent: 10),
  };

  void _set(PatternForm pattern) => setState(() => _chosen = pattern);

  /// The chosen way with other numbers.
  void _with({Weight? add, StepBackForm? back}) {
    _add = add ?? _add;
    _back = back ?? _back;
    _set(switch (_chosen) {
      PatternFormAddWeight(back: final had) => PatternFormAddWeight(
        add: _add,
        back: had == null && back == null ? null : _back,
      ),
      PatternFormRepsFirst() => PatternFormRepsFirst(add: _add),
      PatternFormByRpe() => PatternFormByRpe(add: _add),
      PatternFormSteps() => PatternFormSteps(add: _add, lessPercent: _back.lessPercent),
      PatternFormOfMax() => PatternFormOfMax(raise: _add),
      final other => other!,
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final chosen = _chosen;
    final add = _AddRow(
      weight: _add,
      onChanged: (add) => _with(add: add),
    );
    Widget less(double percent, ValueChanged<double> onChanged) => NumberRow(
      key: const Key('pattern-less'),
      label: s.es('patLess'),
      value: percent,
      unit: '%',
      step: 2.5,
      least: 2.5,
      most: 50,
      onChanged: onChanged,
    );
    Widget card(String key, PatternForm pattern, bool selected, [List<Widget> own = const []]) =>
        ChoiceCard(
          key: Key('pattern-$key'),
          title: s.es('pat_$key'),
          sub: s.es('pat_${key}_sub'),
          selected: selected,
          onTap: () => _set(selected ? chosen! : pattern),
          children: [
            if (selected) ...patternMoves(s, chosen!).map(MoveLine.new),
            if (own.isNotEmpty) const SizedBox(height: Space.x2),
            ...own,
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            key: const Key('patterns'),
            padding: EdgeInsets.zero,
            children: [
              card(
                'add',
                PatternFormAddWeight(add: _add, back: _back),
                chosen is PatternFormAddWeight,
                [
                  add,
                  if (chosen case PatternFormAddWeight(:final back)) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: Targets.gym),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.es('patBack'),
                              style: context.type.body.copyWith(color: context.tokens.fgDim),
                            ),
                          ),
                          Switch(
                            key: const Key('pattern-back'),
                            value: back != null,
                            onChanged: (on) =>
                                _set(PatternFormAddWeight(add: _add, back: on ? _back : null)),
                          ),
                        ],
                      ),
                    ),
                    if (back != null) ...[
                      NumberRow(
                        key: const Key('pattern-misses'),
                        label: s.es('patMisses'),
                        value: back.misses.toDouble(),
                        step: 1,
                        least: 1,
                        most: 5,
                        onChanged: (misses) => _with(
                          back: StepBackForm(
                            misses: misses.round(),
                            lessPercent: _back.lessPercent,
                          ),
                        ),
                      ),
                      less(
                        back.lessPercent,
                        (percent) => _with(
                          back: StepBackForm(misses: _back.misses, lessPercent: percent),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
              card('reps', PatternFormRepsFirst(add: _add), chosen is PatternFormRepsFirst, [add]),
              card(
                'steps',
                PatternFormSteps(add: _add, lessPercent: _back.lessPercent),
                chosen is PatternFormSteps,
                [
                  add,
                  less(
                    _back.lessPercent,
                    (percent) => _with(
                      back: StepBackForm(misses: _back.misses, lessPercent: percent),
                    ),
                  ),
                ],
              ),
              card('rpe', PatternFormByRpe(add: _add), chosen is PatternFormByRpe, [add]),
              card('max', const PatternFormOfMax(), chosen is PatternFormOfMax, [
                if (chosen case PatternFormOfMax(:final raise)) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Targets.gym),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.es('patRaise'),
                            style: context.type.body.copyWith(color: context.tokens.fgDim),
                          ),
                        ),
                        Switch(
                          value: raise != null,
                          onChanged: (on) => _set(PatternFormOfMax(raise: on ? _add : null)),
                        ),
                      ],
                    ),
                  ),
                  if (raise != null) add,
                ],
              ]),
              card('stay', const PatternFormStay(), chosen is PatternFormStay),
              card('choose', const PatternFormChoose(), chosen is PatternFormChoose),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.x2),
                child: SettingsRow(
                  key: const Key('pattern-rules'),
                  icon: Icons.account_tree_outlined,
                  label: s.es('ownRules'),
                  sub: s.es('ownRulesSub'),
                  onTap: () => Navigator.of(context).pop(const PatternChoice.rules()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.x2),
        PrimaryButton(
          key: const Key('pattern-use'),
          label: s.es('useThis'),
          onPressed: chosen == null ? null : () => Navigator.of(context).pop(PatternChoice(chosen)),
        ),
      ],
    );
  }
}

/// How much is added: through the steps that plates can make, small ones included.
class _AddRow extends StatelessWidget {
  const _AddRow({required this.weight, required this.onChanged});

  final Weight weight;
  final ValueChanged<Weight> onChanged;

  static const _kg = [0.5, 1.0, 1.25, 2.0, 2.5, 5.0, 7.5, 10.0, 15.0, 20.0];
  static const _lb = [1.0, 2.0, 2.5, 5.0, 10.0, 15.0, 20.0, 25.0, 45.0];

  @override
  Widget build(BuildContext context) {
    final steps = isKg(weight.unit) ? _kg : _lb;
    final less = steps.where((step) => step < weight.value).lastOrNull;
    final more = steps.where((step) => step > weight.value).firstOrNull;
    void set(double value) => onChanged(Weight(value: value, unit: weight.unit));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Targets.gym),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.s.es('patAdd'),
              style: context.type.body.copyWith(color: context.tokens.fgDim),
            ),
          ),
          SmallStepper(
            key: const Key('pattern-add'),
            value: number(weight.value),
            unit: unitText(weight.unit),
            width: 76,
            minusLabel: context.s.t('less'),
            plusLabel: context.s.t('more'),
            onMinus: less == null ? null : () => set(less),
            onPlus: more == null ? null : () => set(more),
          ),
        ],
      ),
    );
  }
}
