/// What stands in a conversation: questions, answers, what was looked up, charts, proposals,
/// and what goes on now or went wrong.
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_controller.dart';
import 'agent_strings.dart';
import 'chat_chart.dart';
import 'chat_text.dart';
import 'proposal_card.dart';

/// Every item of a conversation, the oldest first. What was looked up one after another is
/// one line.
class ChatItems extends StatelessWidget {
  const ChatItems({super.key, required this.agent});

  final AgentController agent;

  /// A question this long after the last one gets its day and time.
  static const _pause = 60 * 60 * 1000.0;

  @override
  Widget build(BuildContext context) {
    final items = agent.items;
    final writing = agent.phase is ChatPhaseWriting;
    final children = <Widget>[];
    double? asked;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final key = ValueKey(chatItemId(item));
      final Widget child;
      switch (item) {
        case ChatItemQuestion(:final at):
          if (asked == null || at - asked > _pause) children.add(_When(at: at));
          asked = at;
          final waits = item.steered && agent.busy && i == items.length - 1;
          child = _Question(text: item.text, note: waits);
        case ChatItemAnswer():
          child = _Answer(
            answer: item,
            writing: writing && i == items.length - 1,
          );
        case ChatItemRead():
          final lines = [item.value];
          while (i + 1 < items.length && items[i + 1] is ChatItemRead) {
            lines.add((items[++i] as ChatItemRead).value);
          }
          child = ReadLines(lines: lines);
        case ChatItemChart(:final value):
          child = ChatChartCard(chart: value);
        case ChatItemProposal(:final value):
          child = ProposalCard(proposal: value, agent: agent);
        case ChatItemShortened():
          child = _Note(AgentStrings(context.s).shortened);
        default:
          continue;
      }
      children.add(KeyedSubtree(key: key, child: child));
      children.add(const SizedBox(height: Space.x4));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

class _When extends StatelessWidget {
  const _When({required this.at});

  final double at;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x2, bottom: Space.x4),
    child: Text(
      '${dateText(context.s, at)}, ${timeText(at)}',
      textAlign: TextAlign.center,
      style: context.type.label.copyWith(
        color: context.tokens.fgMuted,
        fontWeight: FontWeight.w400,
        fontFeatures: tabular,
      ),
    ),
  );
}

class _Question extends StatelessWidget {
  const _Question({required this.text, required this.note});

  final String text;

  /// It is not read yet: the assistant is still at the step before.
  final bool note;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    const round = Radius.circular(20);
    return Padding(
      padding: const EdgeInsets.only(left: Space.x8 + Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 11),
            decoration: BoxDecoration(
              color: t.surfaceHi,
              border: Border.all(color: t.borderSubtle, width: hairline(context)),
              borderRadius: const BorderRadius.only(
                topLeft: round,
                topRight: round,
                bottomLeft: round,
                bottomRight: Radius.circular(6),
              ),
            ),
            child: SelectionArea(child: Text(text, style: type.body)),
          ),
          if (note)
            Padding(
              padding: const EdgeInsets.only(top: Space.x1),
              child: Text(
                AgentStrings(context.s).steered,
                style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
              ),
            ),
        ],
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.answer, required this.writing});

  final ChatItemAnswer answer;
  final bool writing;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final note = switch (answer.end) {
      AnswerEndStopped() => w.stoppedHere,
      AnswerEndLength() => w.lengthHere,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (answer.blocks.isNotEmpty) ChatText(blocks: answer.blocks, writing: writing),
        if (note != null && !writing)
          Padding(
            padding: EdgeInsets.only(top: answer.blocks.isEmpty ? 0 : Space.x2),
            child: _Note(note),
          ),
        if (answer.tokens case final tokens? when !writing)
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: _Note(w.tokens(tokens)),
          ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.type.label.copyWith(color: context.tokens.fgMuted, fontWeight: FontWeight.w400),
  );
}

/// What was looked up: one line, and with a tap each thing on its own.
class ReadLines extends StatefulWidget {
  const ReadLines({super.key, required this.lines});

  final List<ToolLine> lines;

  @override
  State<ReadLines> createState() => _ReadLinesState();
}

class _ReadLinesState extends State<ReadLines> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final style = context.type.label.copyWith(
      color: t.fgMuted,
      fontWeight: FontWeight.w400,
      fontFeatures: tabular,
    );
    final lines = widget.lines;
    final single = lines.length == 1;
    final head = Row(
      children: [
        Icon(
          single && lines.single.failed ? Icons.search_off_rounded : Icons.menu_book_rounded,
          size: 18,
          color: t.fgFaint,
        ),
        const SizedBox(width: Space.x2),
        Flexible(
          child: Text(
            single ? w.read(lines.single) : w.readTogether(lines.length),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (!single) ...[
          const SizedBox(width: Space.x1),
          AnimatedRotation(
            turns: _open ? 0.5 : 0,
            duration: Motion.of(context, Motion.small),
            child: Icon(Icons.expand_more_rounded, size: 18, color: t.fgFaint),
          ),
        ],
      ],
    );
    if (single) return head;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pressable(
          key: const Key('read-lines'),
          onTap: () => setState(() => _open = !_open),
          pressedScale: 1,
          overlay: false,
          semanticLabel: w.readTogether(lines.length),
          excludeChildSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Targets.min),
            child: head,
          ),
        ),
        AnimatedSize(
          duration: Motion.of(context, Motion.small),
          curve: Motion.enter,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(left: 26, bottom: Space.x2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text(w.read(line), style: style),
                        ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// What the assistant does now: a dot that breathes and a few words.
class PhaseLine extends StatefulWidget {
  const PhaseLine({super.key, required this.phase});

  final ChatPhase phase;

  @override
  State<PhaseLine> createState() => _PhaseLineState();
}

class _PhaseLineState extends State<PhaseLine> with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.value = 1;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final words = AgentStrings(context.s).phase(widget.phase);
    return Semantics(
      liveRegion: true,
      label: words,
      excludeSemantics: true,
      child: SizedBox(
        height: 28,
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: Center(
                child: RepaintBoundary(
                  child: FadeTransition(
                    opacity: Tween(begin: 0.35, end: 1.0).animate(_breath),
                    child: ScaleTransition(
                      scale: Tween(begin: 0.8, end: 1.0).animate(_breath),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Space.x2),
            Flexible(
              child: Text(
                words,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.label.copyWith(color: t.fgDim),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Why it stopped, what the service said, and the way on.
class FaultCard extends StatelessWidget {
  const FaultCard({super.key, required this.fault, this.onGoOn, this.onSettings});

  final AgentFault fault;
  final VoidCallback? onGoOn;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final settings = AgentStrings.needsSettings(fault.kind);
    final said = fault.said?.trim() ?? '';
    return FittinCard(
      key: const Key('agent-fault'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline_rounded, size: 22, color: t.danger),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.faultTitle(fault.kind), style: type.heading),
                    const SizedBox(height: Space.x1),
                    Text(
                      w.faultBody(fault.kind, web: kIsWeb),
                      style: type.body.copyWith(color: t.fgDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (said.isNotEmpty) ...[
            const SizedBox(height: Space.x3),
            Container(
              padding: const EdgeInsets.all(Space.x3),
              decoration: BoxDecoration(
                color: t.inkFill,
                borderRadius: BorderRadius.circular(Radii.inner),
              ),
              child: Text(
                said,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
              ),
            ),
          ],
          if (settings ? onSettings != null : onGoOn != null) ...[
            const SizedBox(height: Space.x4),
            SecondaryButton(
              key: Key(settings ? 'fault-settings' : 'fault-go-on'),
              label: settings ? w.openSettings : w.goOn,
              icon: settings ? Icons.tune_rounded : Icons.refresh_rounded,
              onPressed: settings ? onSettings : onGoOn,
            ),
          ],
        ],
      ),
    );
  }
}
