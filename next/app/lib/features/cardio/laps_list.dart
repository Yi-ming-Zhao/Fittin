/// Laps, one under the other: number, distance, time and how fast, with a bar that shows the
/// fast ones at a glance.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'cardio_format.dart';

class LapsList extends StatelessWidget {
  const LapsList({super.key, required this.laps, required this.tempo, this.running});

  final List<LapView> laps;
  final Tempo tempo;

  /// The lap that goes on, on top and brighter.
  final LapView? running;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final running = this.running;
    final rows = [
      if (running != null) _LapRow(lap: running, tempo: tempo, live: true),
      for (final lap in running == null ? laps : laps.reversed)
        _LapRow(lap: lap, tempo: tempo, live: false),
    ];
    return FittinCard(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x2),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Container(height: hairline(context), color: t.borderSubtle),
            row,
          ],
        ],
      ),
    );
  }
}

class _LapRow extends StatelessWidget {
  const _LapRow({required this.lap, required this.tempo, required this.live});

  final LapView lap;
  final Tempo tempo;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final how = tempoText(tempo, pace: lap.pace, speed: lap.speed);
    final facts = type.numInline.copyWith(fontSize: 15, height: 20 / 15);
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(
                  width: 26 * scale,
                  child: Text(
                    '${lap.number}',
                    style: facts.copyWith(color: live ? t.accent : t.fgMuted),
                  ),
                ),
                if (lap.km != null)
                  Expanded(
                    child: Text(
                      // A full kilometre needs no decimals.
                      lap.automatic && kmNumber(lap.km!) == '1.00' ? '1 km' : kmText(lap.km!),
                      maxLines: 1,
                      style: type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
                    ),
                  )
                else
                  const Spacer(),
                Text(
                  secondsText(lap.seconds),
                  style: facts.copyWith(color: how == null ? t.fg : t.fgDim),
                ),
                if (how != null) ...[
                  const SizedBox(width: Space.x3),
                  SizedBox(
                    width: 92 * scale,
                    child: Text(how, maxLines: 1, textAlign: TextAlign.right, style: facts),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 7),
            ProgressStrip(
              value: lap.share,
              height: 3,
              color: live ? t.accent : t.accent.withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }
}

/// Time, distance and how fast, side by side in one card.
class CardioFacts extends StatelessWidget {
  const CardioFacts({super.key, required this.facts, this.size = NumSize.stat});

  /// Label, number, unit.
  final List<(String, String, String?)> facts;
  final NumSize size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (label, number, unit)) in facts.indexed) ...[
            if (i > 0)
              VerticalDivider(width: Space.x6, thickness: hairline(context), color: t.borderSubtle),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(label),
                  const SizedBox(height: Space.x2),
                  BigNum(number, unit: unit, size: size, color: number == '—' ? t.fgFaint : null),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The unit of a card's tempo and its number, or a dash.
(String, String, String?) tempoFact(
  BuildContext context,
  String pace,
  String speed,
  Tempo tempo, {
  required double? paceValue,
  required double? speedValue,
}) {
  final value = tempoValue(tempo, pace: paceValue, speed: speedValue);
  final label = tempo is TempoKmPerHour ? speed : pace;
  return value == null ? (label, '—', null) : (label, value.$1, value.$2);
}
