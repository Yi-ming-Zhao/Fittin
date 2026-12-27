/// Small pieces the screens of the Plans tab share.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plan_words.dart';
import 'plans_strings.dart';

/// A small outlined word that is not a button: a day's name on a plan card (1.6).
class HairTag extends StatelessWidget {
  const HairTag(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: t.border, width: hairline(context)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.type.label.copyWith(color: color ?? t.fgDim),
      ),
    );
  }
}

/// An accent dot and a short state: "Active · Week 5 of 12".
class ActiveMark extends StatelessWidget {
  const ActiveMark(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
        ),
        const SizedBox(width: Space.x2),
        Flexible(child: Eyebrow(text, color: t.accent)),
      ],
    );
  }
}

/// Days a week, weeks and exercises, in three equal columns.
class PlanStats extends StatelessWidget {
  const PlanStats({super.key, required this.program, this.large = false});

  final ProgramCard program;

  /// On the plan's own page the numbers are larger.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in [
          (s.ps('daysAWeek'), program.daysAWeek),
          (s.ps('weeks'), program.weeks),
          (s.ps('exercises'), program.exercises),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: Space.x1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Shrinks before it is cut: three words share a 320 px phone.
                  FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(label)),
                  SizedBox(height: large ? Space.x2 : Space.x1),
                  BigNum('$value', size: large ? NumSize.stat : NumSize.inline),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// What a button opens that comes with a later step: what it will do, said plainly.
Future<void> showLater(
  BuildContext context, {
  required String title,
  required String body,
  required IconData icon,
}) {
  final s = context.appRead.s;
  return showFittinSheet<void>(
    context,
    title: title,
    builder: (context) => SingleChildScrollView(
      child: EmptyState(
        icon: icon,
        tag: s.ps('laterTag'),
        title: title,
        body: body,
        action: s.ps('laterClose'),
        onAction: () => Navigator.of(context).pop(),
      ),
    ),
  );
}

/// A hairline across a card.
class PlanDivider extends StatelessWidget {
  const PlanDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: hairline(context), color: context.tokens.borderSubtle);
}

/// One sentence of how a weight moves, with a mark for its direction.
class MoveLine extends StatelessWidget {
  const MoveLine(this.move, {super.key});

  final Move move;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: Space.x1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(
              switch (move.kind) {
                MoveKind.up => Icons.north_east_rounded,
                MoveKind.step => Icons.east_rounded,
                MoveKind.reset => Icons.replay_rounded,
                MoveKind.note => Icons.remove_rounded,
              },
              size: 16,
              color: t.fgMuted,
            ),
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(move.text, style: context.type.body.copyWith(color: t.fgDim)),
          ),
        ],
      ),
    );
  }
}
