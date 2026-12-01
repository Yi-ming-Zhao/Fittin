import 'strength_hardware.dart';
import 'package:flutter/material.dart';
import 'package:fittin_v2/src/presentation/theme/fittin_theme.dart';

/// A fixed/adjustable dumbbell, deliberately not a barbell plate prescription.
class DumbbellWeightPreview extends StatelessWidget {
  const DumbbellWeightPreview({
    super.key,
    required this.theme,
    required this.weight,
    required this.unit,
    required this.perHand,
    required this.isChinese,
  });
  final FittinTheme theme;
  final double weight;
  final String unit;
  final bool perHand;
  final bool isChinese;

  @override
  Widget build(BuildContext context) {
    final value = weight.toStringAsFixed(
      weight == weight.roundToDouble() ? 0 : 1,
    );
    final label = perHand
        ? (isChinese ? '每只哑铃' : 'PER DUMBBELL')
        : (isChinese ? '合计负重' : 'COMBINED LOAD');
    final displayUnit = unit == 'lbs' ? 'lb' : unit;
    return Semantics(
      key: const ValueKey('dumbbell-weight-preview'),
      label: '$label $value $displayUnit',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 134),
              child: StrengthHardware(
                dumbbellKg:
                    (unit == 'lbs' ? weight * 0.45359237 : weight) /
                    (perHand ? 1 : 2),
                faceLabel: perHand ? '$value $displayUnit' : '',
                description: '$label $value $displayUnit',
                zh: isChinese,
                height: 124,
              ),
            ),
          ),
          Text(
            '$value $displayUnit · $label',
            style: theme.uiStyle(12, theme.fgDim, FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
