/// The plates of a set, from a tap on the bar: the bar as it is loaded, the sum, and what to
/// change since the set before.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';

Future<void> showPlates(BuildContext context, SetView set) {
  final s = context.appRead.s;
  final plates = shownPlates(set)!, total = shownWeight(set)!;
  final changes = set.plateChanges;
  return showFittinSheet<void>(
    context,
    title: weightText(total),
    eyebrow: s.ss('platesTitle'),
    builder: (context) => SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoadedPlates(plates: plates, total: total),
          if (changes != null) PlateChangeLine(plates: plates, changes: changes),
        ],
      ),
    ),
  );
}

/// The bar and "20 bar + 2 × 41.25 = 102.5 kg".
class LoadedPlates extends StatelessWidget {
  const LoadedPlates({super.key, required this.plates, required this.total});

  final Plates plates;
  final Weight total;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlateBar(plates: plates),
      const SizedBox(height: Space.x2),
      Text(
        _sum(context.s),
        textAlign: TextAlign.center,
        style: context.type.label.copyWith(color: context.tokens.fgMuted),
      ),
      if (plates.overSleeve) ...[
        const SizedBox(height: Space.x3),
        Row(
          key: const Key('plates-too-many'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, size: 20, color: context.tokens.warning),
            const SizedBox(width: Space.x2),
            Expanded(child: Text(context.s.ss('platesTooMany'), style: context.type.body)),
          ],
        ),
      ],
    ],
  );

  String _sum(Strings s) {
    final sum = s.t(plates.bothSides ? 'barSum' : 'oneSum', {
      'bar': number(plates.bar.value),
      'side': number(sideTotal(plates)),
      'w': weightText(total),
    });
    if (plates.collarEach.value <= 0) return sum;
    return '$sum, ${s.t('collars', {'w': weightText(plates.collarEach)})}';
  }
}

/// "Per side: take off 15, add 20", or "No change".
class PlateChangeLine extends StatelessWidget {
  const PlateChangeLine({super.key, required this.plates, required this.changes});

  final Plates plates;
  final List<PlateChange> changes;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(context.s.ss('platesChange'), top: Space.x5),
      Text(
        plateChangeText(context.s, changes, bothSides: plates.bothSides),
        key: const Key('plate-changes'),
        style: context.type.body.copyWith(
          fontSize: 18,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

String plateChangeText(Strings s, List<PlateChange> changes, {required bool bothSides}) {
  if (changes.isEmpty) return s.ss('platesNoChange');
  String list(Iterable<PlateChange> some) => [
    for (final one in some)
      one.count.abs() == 1
          ? number(one.plate.value)
          : '${one.count.abs()} × ${number(one.plate.value)}',
  ].join(' + ');
  final off = changes.where((one) => one.count < 0), on = changes.where((one) => one.count > 0);
  final what = [
    if (off.isNotEmpty) s.ss('platesOff', {'what': list(off)}),
    if (on.isNotEmpty) s.ss('platesOn', {'what': list(on)}),
  ].join(s.zh ? '，' : ', ');
  return bothSides ? s.ss('platesSide', {'what': what}) : what;
}
