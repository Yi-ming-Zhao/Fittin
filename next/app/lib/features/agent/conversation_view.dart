/// The open conversation: its messages, which stay at the newest while the lifter does not
/// scroll away, and a way back to it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_controller.dart';
import 'agent_settings_screen.dart';
import 'agent_strings.dart';
import 'chat_items.dart';

class ConversationView extends StatefulWidget {
  const ConversationView({super.key, required this.agent});

  final AgentController agent;

  @override
  State<ConversationView> createState() => ConversationViewState();
}

class ConversationViewState extends State<ConversationView> {
  final _scroll = ScrollController();
  final _hold = _Hold();

  /// Laid out once without its messages, so that the first frame with them is at the end.
  bool _ready = false;
  bool _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Goes to the newest message and stays there while it grows.
  void follow() {
    _hold.at = _HoldAt.end;
    if (_away) setState(() => _away = false);
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  bool _scrolled(ScrollUpdateNotification notification) {
    final left = notification.metrics.extentAfter;
    if ((notification.scrollDelta ?? 0) < 0 && left > 1) {
      _hold.at = _HoldAt.start;
    } else if (left < 24) {
      _hold.at = _HoldAt.end;
    }
    final away = _hold.at != _HoldAt.end && left > 160;
    if (away != _away) setState(() => _away = away);
    return false;
  }

  Future<void> _earlier() async {
    // What is on screen stays where it is while messages come in above it.
    _hold.at = _HoldAt.fromEnd;
    await widget.agent.readEarlier();
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _hold.at = _HoldAt.start);
    }
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final w = AgentStrings(context.s);
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final phase = agent.phase;
    final last = agent.items.lastOrNull;
    // While words arrive under it, the answer itself shows that something goes on.
    final quiet =
        phase is ChatPhaseWriting && last is ChatItemAnswer && last.blocks.isNotEmpty;
    return Stack(
      children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: _scrolled,
          child: SingleChildScrollView(
            key: const Key('conversation'),
            controller: _scroll,
            physics: _HoldPhysics(_hold, parent: const AlwaysScrollableScrollPhysics()),
            padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x4),
            child: !_ready
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (agent.opening)
                        const _Opening()
                      else ...[
                        if (agent.earlier != null)
                          Center(
                            child: TextAction(
                              key: const Key('chat-earlier'),
                              label: w.earlier,
                              onPressed: _earlier,
                            ),
                          ),
                        ChatItems(agent: agent),
                        if (phase is ChatPhaseFailed)
                          FaultCard(
                            fault: phase.value,
                            onGoOn: agent.resume,
                            onSettings: () => openAgentSettings(context),
                          )
                        else if (agent.busy && !quiet)
                          PhaseLine(phase: phase),
                      ],
                    ],
                  ),
          ),
        ),
        const PageFade(),
        Positioned(
          left: 0,
          right: 0,
          bottom: Space.x2,
          child: Center(
            child: AnimatedSwitcher(
              duration: Motion.of(context, Motion.small),
              child: _away ? _ToLatest(onTap: follow) : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToLatest extends StatelessWidget {
  const _ToLatest({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = AgentStrings(context.s).toLatest;
    return Pressable(
      key: const Key('to-latest'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      semanticLabel: label,
      excludeChildSemantics: true,
      child: SizedBox(
        height: Targets.min,
        child: Center(
          widthFactor: 1,
          child: GlassSurface(
            floating: true,
            borderRadius: BorderRadius.circular(20),
            padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2, Space.x4, Space.x2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_downward_rounded, size: 18, color: t.fgDim),
                const SizedBox(width: 6),
                Text(label, style: context.type.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Opening extends StatelessWidget {
  const _Opening();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(alignment: Alignment.centerRight, child: Skeleton(width: 220, height: 44, radius: 20)),
      SizedBox(height: Space.x6),
      Skeleton(height: 14),
      SizedBox(height: Space.x3),
      Skeleton(height: 14),
      SizedBox(height: Space.x3),
      Align(alignment: Alignment.centerLeft, child: Skeleton(width: 180, height: 14)),
    ],
  );
}

/// What stays in place when the messages get longer.
enum _HoldAt { start, end, fromEnd }

class _Hold {
  _HoldAt at = _HoldAt.end;
}

class _HoldPhysics extends ScrollPhysics {
  const _HoldPhysics(this.hold, {super.parent});

  final _Hold hold;

  @override
  _HoldPhysics applyTo(ScrollPhysics? ancestor) =>
      _HoldPhysics(hold, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) => switch (hold.at) {
    _HoldAt.end => newPosition.maxScrollExtent,
    _HoldAt.fromEnd =>
      newPosition.pixels + newPosition.maxScrollExtent - oldPosition.maxScrollExtent,
    _HoldAt.start => super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    ),
  };
}
