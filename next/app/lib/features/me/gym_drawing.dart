/// What a gym has, in one line and as a loaded bar.
library;

import '../../app/format.dart';
import '../../bridge/core.dart';
import 'me_strings.dart';

/// The weight the bar is shown with until the lifter tries another: heavy enough to need
/// most sizes of plates.
Weight usualSample(WeightUnit unit) => Weight(value: isKg(unit) ? 142.5 : 315, unit: unit);

/// "1–10 and 12.5–50 kg", "None".
String rowsText(Strings s, List<WeightRow> rows) {
  if (rows.isEmpty) return s.ms('none');
  String range(WeightRow row) => sameWeight(row.first, row.last)
      ? number(row.first.value)
      : '${number(row.first.value)}–${number(row.last.value)}';
  final unit = rows.first.first.unit;
  if (rows.any((row) => row.first.unit != unit)) {
    return rows.map((row) => '${range(row)} ${unitText(row.first.unit)}').join(', ');
  }
  return '${rows.map(range).join(', ')} ${unitText(unit)}';
}

/// "20 kg bar · plates 25 to 1.25 kg · dumbbells to 50 kg".
String gymSummary(Strings s, GymForm form) {
  final main = form.bars.where((bar) => bar.id == form.mainBar).firstOrNull;
  final plates = form.plates.where((stock) => stock.pairs > 0).toList();
  return [
    if (main == null) s.ms('sumNoBar') else s.ms('sumBar', {'w': weightText(main.weight)}),
    if (form.bars.length > 1) s.mn('sumMoreBars', form.bars.length - 1),
    if (plates.isEmpty)
      s.ms('sumNoPlates')
    else
      s.ms('sumPlates', {
        'max': number(plates.first.plate.value),
        'min': weightText(plates.last.plate),
      }),
    if (form.dumbbells.isEmpty)
      s.ms('sumNoDumbbells')
    else
      s.ms('sumDumbbells', {'max': weightText(form.dumbbells.last.last)}),
  ].join(' · ');
}
