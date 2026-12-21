/// A number and its unit on one baseline: the hero of the design (1.6 `FittinBigNum`).
/// The unit is small and dim; the number shrinks to fit its box before anything wraps.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import 'rolling_number.dart';

enum NumSize { hero, stat, inline }

class BigNum extends StatelessWidget {
  const BigNum(
    this.value, {
    super.key,
    this.unit,
    this.size = NumSize.stat,
    this.color,
    this.unitColor,
    this.roll = false,
    this.align = Alignment.centerLeft,
    this.fit = true,
    this.semanticsLabel,
  });

  /// Already formatted: "102.5", "1:45", "BW", "—".
  final String value;

  /// "kg", "lb", "%", "t"…; nothing for a count.
  final String? unit;
  final NumSize size;
  final Color? color;
  final Color? unitColor;

  /// Digits roll when the value changes (weights on a stepper, a countdown).
  final bool roll;
  final AlignmentGeometry align;

  /// Shrinks to the width it is given instead of overflowing.
  final bool fit;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final base = switch (size) {
      NumSize.hero => type.numHero,
      NumSize.stat => type.numStat,
      NumSize.inline => type.numInline,
    };
    final number = color == null ? base : base.copyWith(color: color);
    final unitStyle = type.unitFor(number);
    final unitText = unit == null || unit!.isEmpty ? null : unit!;
    final label = semanticsLabel ?? (unitText == null ? value : '$value $unitText');
    Widget child;
    if (roll) {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          RollingNumber(value, style: number),
          if (unitText != null)
            Text(
              ' $unitText',
              style: unitColor == null ? unitStyle : unitStyle.copyWith(color: unitColor),
            ),
        ],
      );
    } else {
      child = Text.rich(
        TextSpan(
          children: [
            TextSpan(text: value, style: number),
            if (unitText != null)
              TextSpan(
                text: ' $unitText',
                style: unitColor == null ? unitStyle : unitStyle.copyWith(color: unitColor),
              ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      );
    }
    child = Semantics(label: label, excludeSemantics: true, child: child);
    if (!fit) return child;
    return FittedBox(fit: BoxFit.scaleDown, alignment: align, child: child);
  }
}
