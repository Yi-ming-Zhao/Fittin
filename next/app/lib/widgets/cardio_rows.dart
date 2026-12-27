/// Cardio in pages that are not its own: a line for an activity, and its numbers side by side.
library;

import 'package:material_ui/material_ui.dart';

import '../app/cardio_format.dart';
import '../bridge/core.dart';
import '../design/design.dart';

/// An activity on one line: its drawing in the colour of cardio, its name, how long and how far.
class CardioLine extends StatelessWidget {
  const CardioLine({super.key, required this.card, this.day, required this.onTap});

  final CardioCard card;

  /// "Wed": in the list of a week.
  final String? day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final facts = type.numInline.copyWith(fontSize: 14, height: 20 / 14);
    final quiet = facts.copyWith(color: t.fgMuted);
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x2),
          child: Row(
            children: [
              Icon(cardioIcon(card.icon), size: 22, color: t.info),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Text(
                  card.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.heading.copyWith(fontSize: 16),
                ),
              ),
              if (day != null) ...[const SizedBox(width: Space.x3), Text(day!, style: quiet)],
              const SizedBox(width: Space.x3),
              Text(secondsText(card.seconds), style: card.km == null ? facts : quiet),
              if (card.km != null) ...[
                const SizedBox(width: Space.x3),
                Text(kmText(card.km!), style: facts),
              ],
            ],
          ),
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
