/// Every change the lifter confirmed, with what it changed and Undo while it can be undone.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_api.dart';
import 'agent_controller.dart';
import 'agent_strings.dart';
import 'proposal_card.dart';

void openAgentChanges(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const AgentChangesScreen()));

class AgentChangesScreen extends StatefulWidget {
  const AgentChangesScreen({super.key});

  @override
  State<AgentChangesScreen> createState() => _AgentChangesScreenState();
}

class _AgentChangesScreenState extends State<AgentChangesScreen> {
  List<AgentProposal>? _changes;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    if (_failure != null) setState(() => _failure = null);
    final loaded = await app.attempt(() async {
      try {
        return (await app.core.agentChanges(), null);
      } on CoreFailed catch (error) {
        return (null, error.failure);
      }
    });
    if (loaded == null || !mounted) return;
    setState(() {
      _changes = loaded.$1 ?? _changes;
      _failure = loaded.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final w = AgentStrings(s);
    final agent = AgentController.of(app);
    final changes = _changes;
    final failure = _failure;
    final type = context.type;
    final t = context.tokens;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          eyebrow: w.assistant,
          title: w.changes,
          subtitle: w.changesSub,
          back: true,
        ),
        if (failure != null)
          FittinCard(
            child: ErrorState(
              title: w.errLoad,
              body: failureText(s, failure),
              onRetry: _load,
            ),
          )
        else if (changes == null)
          for (var i = 0; i < 3; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: Space.cardGap),
              child: SkeletonCard(leading: true, lines: [0.6, 0.4]),
            )
        else if (changes.isEmpty)
          FittinCard(
            child: EmptyState(
              icon: Icons.published_with_changes_rounded,
              title: w.noChanges,
              body: w.noChangesBody,
            ),
          )
        else
          for (final (i, change) in changes.indexed) ...[
            if (i == 0 || dateText(s, changes[i - 1].at) != dateText(s, change.at))
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : Space.x4, bottom: Space.x2),
                child: Text(
                  dateText(s, change.at),
                  style: type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
                ),
              ),
            FittinCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecidedLine(proposal: change, agent: agent, onUndone: (_) => _load()),
                  if (change.why.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.x2),
                      child: Text(
                        change.why,
                        style: type.label.copyWith(
                          color: t.fgDim,
                          fontWeight: FontWeight.w400,
                          fontFeatures: tabular,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.cardGap),
          ],
      ],
    );
  }
}
