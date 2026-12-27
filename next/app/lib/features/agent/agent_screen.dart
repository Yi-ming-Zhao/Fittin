/// The AI tab: without a model what the assistant is for, with one an empty conversation
/// with questions to begin with, and then the conversation.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_controller.dart';
import 'agent_settings_screen.dart';
import 'agent_strings.dart';
import 'chats_sheet.dart';
import 'composer.dart';
import 'conversation_view.dart';

class AgentScreen extends StatefulWidget {
  const AgentScreen({super.key});

  @override
  State<AgentScreen> createState() => _AgentScreenState();
}

class _AgentScreenState extends State<AgentScreen> {
  final _conversation = GlobalKey<ConversationViewState>();
  late final AgentController _agent = AgentController.of(context.appRead);

  @override
  void initState() {
    super.initState();
    _agent.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _agent,
    builder: (context, _) {
      final view = _agent.view;
      if (_agent.failure case final failure? when view == null) {
        return _Plain(
          child: ErrorState(
            title: AgentStrings(context.s).errLoad,
            body: failureText(context.s, failure),
            onRetry: _agent.load,
          ),
        );
      }
      if (view == null) return const _Loading();
      if (view.setup == null) return const _Welcome();
      final open = _agent.chat != null || _agent.opening;
      return PageScaffold.body(
        body: open
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Bar(agent: _agent),
                  Expanded(
                    child: ConversationView(key: _conversation, agent: _agent),
                  ),
                ],
              )
            : _Begin(agent: _agent),
        bottomBar: _agent.hasKey
            ? Composer(agent: _agent, onSent: () => _conversation.currentState?.follow())
            : _NeedsKey(host: view.setup!.host),
      );
    },
  );
}

class _Plain extends StatelessWidget {
  const _Plain({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    return PageScaffold(
      children: [
        ScreenHeader(eyebrow: w.assistant, title: w.welcomeTitle),
        FittinCard(child: child),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    return PageScaffold(
      children: [
        ScreenHeader(eyebrow: w.assistant, title: w.welcomeTitle),
        const SkeletonCard(lines: [0.4, 0.9, 0.7], height: 180),
      ],
    );
  }
}

/// The title of the conversation, the other ones, and a new one.
class _Bar extends StatelessWidget {
  const _Bar({required this.agent});

  final AgentController agent;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, Space.x1, side - 6, Space.x1),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                agent.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.heading,
              ),
            ),
          ),
          const SizedBox(width: Space.x2),
          _ChatsButton(agent: agent),
          const SizedBox(width: Space.x1),
          GlassIconButton(
            key: const Key('chat-new'),
            icon: Icons.add_comment_outlined,
            tooltip: w.newChat,
            onPressed: agent.startNew,
          ),
        ],
      ),
    );
  }
}

class _ChatsButton extends StatelessWidget {
  const _ChatsButton({required this.agent});

  final AgentController agent;

  @override
  Widget build(BuildContext context) => GlassIconButton(
    key: const Key('chats'),
    icon: Icons.history_rounded,
    tooltip: AgentStrings(context.s).chats,
    onPressed: () => showChats(context, agent),
  );
}

/// An empty conversation: questions to begin with, about the lifter's own lifts.
class _Begin extends StatelessWidget {
  const _Begin({required this.agent});

  final AgentController agent;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final w = AgentStrings(app.s);
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final lift = app.home?.trends.firstOrNull?.exercise.name;
    final talksOnly = agent.view?.setup?.tested?.tools == false;
    final questions = [
      if (lift != null) (Icons.trending_up_rounded, w.sampleQuestion(lift)),
      if (app.home?.run != null) ...[
        (Icons.event_rounded, w.askNext),
        if (lift != null) (Icons.balance_rounded, w.askMuscles),
        (Icons.self_improvement_rounded, w.askDeload),
      ] else ...[
        if (lift != null) (Icons.query_stats_rounded, w.askReview),
        (Icons.layers_rounded, w.askPlan),
      ],
    ];
    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.fromLTRB(side, Space.x6, side, Space.x6),
          children: [
            ScreenHeader(
              eyebrow: w.assistant,
              title: w.askTitle,
              subtitleWidget: _ModelLine(setup: agent.view!.setup!),
              trailing: [
                _ChatsButton(agent: agent),
                GlassIconButton(
                  key: const Key('agent-settings'),
                  icon: Icons.tune_rounded,
                  tooltip: w.settings,
                  onPressed: () => openAgentSettings(context),
                ),
              ],
            ),
            if (talksOnly) ...[
              FittinCard(
                padding: const EdgeInsets.all(Space.x4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 20, color: t.warning),
                    const SizedBox(width: Space.x3),
                    Expanded(
                      child: Text(
                        w.chatOnlyBody,
                        style: context.type.label.copyWith(color: t.fgDim),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.x6),
            ],
            SectionLabel(w.tryThis, top: 0),
            for (final (i, (icon, question)) in questions.indexed) ...[
              if (i > 0) const SizedBox(height: Space.x2),
              _Suggestion(
                key: Key('suggestion-$i'),
                icon: icon,
                text: question,
                onTap: agent.hasKey ? () => agent.ask(question) : null,
              ),
            ],
          ],
        ),
        const PageFade(),
      ],
    );
  }
}

/// Which model answers, and a dot: it can read the log, or it only talks.
class _ModelLine extends StatelessWidget {
  const _ModelLine({required this.setup});

  final AgentSetup setup;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final (color, note) = switch (setup.tested?.tools) {
      true => (t.success, null),
      false => (t.warning, w.talksOnly),
      null => (t.fgFaint, w.notTested),
    };
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: Space.x2),
        Expanded(
          child: Text(
            [setup.model, ?note].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({super.key, required this.icon, required this.text, required this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FittinCard(
      onTap: onTap,
      semanticLabel: text,
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: t.accent),
          const SizedBox(width: Space.x3),
          Expanded(child: Text(text, style: context.type.body)),
          const SizedBox(width: Space.x2),
          Icon(Icons.north_east_rounded, size: 18, color: t.fgFaint),
        ],
      ),
    );
  }
}

/// A browser forgets the key when the page is closed.
class _NeedsKey extends StatelessWidget {
  const _NeedsKey({required this.host});

  final String host;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            w.enterKeyBody(host),
            textAlign: TextAlign.center,
            style: context.type.label.copyWith(color: context.tokens.fgDim),
          ),
          const SizedBox(height: Space.x3),
          PrimaryButton(
            key: const Key('enter-key'),
            label: w.enterKey,
            icon: Icons.key_rounded,
            onPressed: () => openAgentSettings(context),
          ),
        ],
      ),
    );
  }
}

/// No model yet: what the assistant does, shown with the lifter's own numbers, and what is
/// sent where.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final w = AgentStrings(app.s);
    final t = context.tokens;
    final type = context.type;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final trend = app.home?.trends.firstOrNull;
    return PageScaffold(
      bottomBar: Padding(
        padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x1),
        child: PrimaryButton(
          key: const Key('connect-model'),
          label: w.connect,
          icon: Icons.add_link_rounded,
          onPressed: () => openAgentSettings(context),
        ),
      ),
      children: [
        ScreenHeader(
          eyebrow: w.assistant,
          title: w.welcomeTitle,
          subtitle: w.welcomeBody,
          bottom: Space.x5,
        ),
        FittinCard(
          glow: true,
          highlight: true,
          child: trend == null ? const _SampleQuestions() : _SampleAnswer(trend: trend),
        ),
        const SizedBox(height: Space.x6),
        _Point(Icons.menu_book_rounded, w.pointReads, w.pointReadsBody),
        _Point(Icons.check_circle_outline_rounded, w.pointConfirm, w.pointConfirmBody),
        _Point(Icons.undo_rounded, w.pointUndo, w.pointUndoBody),
        const SizedBox(height: Space.x2),
        Container(height: hairline(context), color: t.borderSubtle),
        const SizedBox(height: Space.x4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(Icons.lock_outline_rounded, size: 18, color: t.fgMuted),
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Text(
                '${w.privacy}\n\n${w.connectNeeds}',
                style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    const round = Radius.circular(18);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: context.tokens.surfaceHi,
          border: Border.all(color: context.tokens.borderSubtle, width: hairline(context)),
          borderRadius: const BorderRadius.only(
            topLeft: round,
            topRight: round,
            bottomLeft: round,
            bottomRight: Radius.circular(6),
          ),
        ),
        child: Text(text, style: context.type.body),
      ),
    );
  }
}

/// A question about the lifter's own best-known lift, answered with the real number.
class _SampleAnswer extends StatelessWidget {
  const _SampleAnswer({required this.trend});

  final LiftTrend trend;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final change = trend.change30d;
    final e1rm = roundEstimate(trend.e1rm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Bubble(w.sampleQuestion(trend.exercise.name)),
        const SizedBox(height: Space.x4),
        Eyebrow(w.chartTitle(trend.exercise.name)),
        const SizedBox(height: Space.x1),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(child: BigNum(number(e1rm.value), unit: unitText(e1rm.unit))),
            if (change != null) ...[
              const SizedBox(width: Space.x4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Delta(
                  change.value > 0
                      ? Trend.up
                      : change.value < 0
                      ? Trend.down
                      : Trend.flat,
                  '${estimateNumber(change).replaceFirst('-', '')}\u00a0${unitText(change.unit)}',
                  over: w.in30Days,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: Space.x2),
        Text(w.fromYourLog, style: type.label.copyWith(color: t.fgMuted)),
      ],
    );
  }
}

/// Without a log yet: what one can ask.
class _SampleQuestions extends StatelessWidget {
  const _SampleQuestions();

  @override
  Widget build(BuildContext context) {
    final questions = AgentStrings(context.s).sampleQuestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, question) in questions.indexed) ...[
          if (i > 0) const SizedBox(height: Space.x2),
          _Bubble(question),
        ],
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: t.accent),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.heading),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
