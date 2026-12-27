/// One of several ways, as a card: the chosen one opens and shows its numbers.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';

class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
    this.children = const [],
  });

  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  /// Shown while it is chosen.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final open = selected && children.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: FittinCard(
        selected: selected,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Pressable(
              onTap: onTap,
              haptic: Haptic.selection,
              pressedScale: 1,
              borderRadius: BorderRadius.circular(Radii.card),
              selected: selected,
              semanticLabel: '$title. $sub',
              excludeChildSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Targets.gym),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x4, Space.x3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: type.body.copyWith(fontWeight: FontWeight.w600)),
                            if (!open && sub.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                sub,
                                style: type.label.copyWith(
                                  color: t.fgMuted,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.x3),
                      Icon(
                        selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                        size: 22,
                        color: selected ? t.accent : t.fgFaint,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (open)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.x4, 0, Space.x2, Space.x3),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
          ],
        ),
      ),
    );
  }
}

/// A label and a number with − and + in a [ChoiceCard].
class NumberRow extends StatelessWidget {
  const NumberRow({
    super.key,
    required this.label,
    required this.value,
    required this.step,
    required this.onChanged,
    this.unit,
    this.least = 0,
    this.most = 1000,
  });

  /// In the unit it has.
  NumberRow.weight({
    Key? key,
    required String label,
    required Weight weight,
    required ValueChanged<Weight> onChanged,
    double? step,
    double least = 0,
  }) : this(
         key: key,
         label: label,
         value: weight.value,
         unit: unitText(weight.unit),
         step: step ?? (isKg(weight.unit) ? 2.5 : 5),
         least: least,
         onChanged: (value) => onChanged(Weight(value: value, unit: weight.unit)),
       );

  final String label;
  final double value;
  final String? unit;
  final double step;
  final double least;
  final double most;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: Targets.gym),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: context.type.body.copyWith(color: context.tokens.fgDim)),
        ),
        SmallStepper(
          value: number(value),
          unit: unit,
          width: 76,
          minusLabel: context.s.t('less'),
          plusLabel: context.s.t('more'),
          onMinus: value > least ? () => onChanged((value - step).clamp(least, most)) : null,
          onPlus: value < most ? () => onChanged((value + step).clamp(least, most)) : null,
        ),
      ],
    ),
  );
}

/// − and + of 48 px around a number in a row: weeks, kilograms, percent.
class SmallStepper extends StatelessWidget {
  const SmallStepper({
    super.key,
    required this.value,
    this.unit,
    required this.minusLabel,
    required this.plusLabel,
    required this.onMinus,
    required this.onPlus,
    this.width = 64,
  });

  final String value;
  final String? unit;
  final String minusLabel;
  final String plusLabel;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget button(IconData icon, String label, VoidCallback? onTap) => Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.92,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: SizedBox.square(
        dimension: Targets.min,
        child: Center(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: t.border),
            ),
            child: Icon(icon, size: 20, color: onTap == null ? t.fgFaint : t.fg),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove_rounded, minusLabel, onMinus),
        SizedBox(
          width: width,
          child: BigNum(
            value,
            unit: unit,
            size: NumSize.inline,
            color: value == '—' ? t.fgFaint : null,
            align: Alignment.center,
          ),
        ),
        button(Icons.add_rounded, plusLabel, onPlus),
      ],
    );
  }
}
