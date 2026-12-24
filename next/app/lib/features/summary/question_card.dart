/// "Raise the bench training max by 2.5 kg?" with Accept and Not now, as the program asks
/// it after a workout.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';

class QuestionCard extends StatefulWidget {
  const QuestionCard({super.key, required this.proposal});

  final ProposalView proposal;

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard> {
  /// Made once, so trying again answers once.
  final _id = newId();
  bool? _answer;

  Future<void> _decide(bool accept) async {
    final app = context.appRead;
    final home = await app.attempt(
      () => app.core.decide(id: _id, proposal: widget.proposal.key, accept: accept),
      retry: again(() => _decide(accept)),
    );
    if (home == null) return;
    if (mounted) setState(() => _answer = accept);
    app.showHome(home);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final answer = _answer;
    if (answer != null) {
      return FittinCard(
        child: Row(
          children: [
            Icon(
              answer ? Icons.check_rounded : Icons.remove_rounded,
              size: 20,
              color: answer ? t.success : t.fgMuted,
            ),
            const SizedBox(width: Space.x3),
            Expanded(child: Text(s.t(answer ? 'propYes' : 'propNo'), style: type.body)),
          ],
        ),
      );
    }
    final fromTo = proposalFromTo(s, widget.proposal);
    return FittinCard(
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(proposalQuestion(s, widget.proposal), style: type.heading),
          if (fromTo != null) ...[
            const SizedBox(height: Space.x1),
            Text(
              fromTo,
              style: type.label.copyWith(
                color: t.fgMuted,
                fontFeatures: type.numInline.fontFeatures,
              ),
            ),
          ],
          const SizedBox(height: Space.x4),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(label: s.t('accept'), onPressed: () => _decide(true)),
              ),
              const SizedBox(width: Space.x2),
              Expanded(
                child: SecondaryButton(label: s.t('notNow'), onPressed: () => _decide(false)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
