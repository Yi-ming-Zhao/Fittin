import 'package:flutter/material.dart';
import '../../domain/weight_tools.dart';
import 'strength_hardware.dart';

class BarbellPlatePreview extends StatelessWidget {
  const BarbellPlatePreview({
    super.key,
    required this.breakdown,
    required this.semanticLabel,
    this.height = 116,
    this.isChinese = false,
  });
  final PlateBreakdownResult breakdown;
  final String semanticLabel;
  final double height;
  final bool isChinese;
  @override
  Widget build(BuildContext context) => StrengthHardware(
    key: const ValueKey('weight-tools-barbell-preview'),
    load: breakdown,
    height: height,
    zh: isChinese,
    description: semanticLabel,
  );
}
