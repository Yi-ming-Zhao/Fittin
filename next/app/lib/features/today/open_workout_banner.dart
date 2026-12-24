/// Another workout that is still open, over Today.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/open_workout.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/common.dart';

class OpenWorkoutBanner extends StatelessWidget {
  const OpenWorkoutBanner({super.key, required this.card});

  final WorkoutCard card;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final twelveHours = DateTime.now().millisecondsSinceEpoch - card.startedAt > 12 * 3600e3;
    final when = twelveHours
        ? s.t('startedOn', {'date': dateText(s, card.startedAt)})
        : s.t('startedAt', {'time': timeText(card.startedAt)});
    return Panel(
      accent: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('inProgress'), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '$when · ${workoutTitle(s, card.title)}',
                  style: TextStyle(fontSize: 14, color: p.fgDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => openSession(context, id: card.id),
            child: Text(s.t('continue')),
          ),
        ],
      ),
    );
  }
}
