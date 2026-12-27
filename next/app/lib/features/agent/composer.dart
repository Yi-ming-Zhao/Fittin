/// Where the lifter writes: a glass field that grows to five lines, with one round button.
/// It sends; while the assistant is at work and nothing is typed, it stops.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../design/design.dart';
import 'agent_controller.dart';
import 'agent_strings.dart';

class Composer extends StatefulWidget {
  const Composer({super.key, required this.agent, this.onSent});

  final AgentController agent;
  final VoidCallback? onSent;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _text = TextEditingController();
  late final _focus = FocusNode(onKeyEvent: _key);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// On a keyboard Enter sends and Shift+Enter begins a new line.
  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final sends =
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed &&
        // While Chinese is typed, Enter takes the letters over.
        !_text.value.composing.isValid;
    if (!sends) return KeyEventResult.ignored;
    _send();
    return KeyEventResult.handled;
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    widget.agent.ask(text);
    widget.onSent?.call();
  }

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final busy = widget.agent.busy;
    final empty = _text.text.trim().isEmpty;
    final stops = busy && empty;
    final media = MediaQuery.of(context);
    // Above the keyboard when that is higher than the tab bar.
    final keyboard = media.viewInsets.bottom - ShellInsets.bottomOf(context);
    const none = InputBorder.none;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.side(media.size.width),
        Space.x2,
        Space.side(media.size.width),
        keyboard > 0 ? keyboard + Space.x2 : Space.x1,
      ),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.fromLTRB(Space.x5, Space.x1, Space.x1, Space.x1),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Targets.min),
                child: Center(
                  heightFactor: 1,
                  child: TextField(
                    key: const Key('ask-field'),
                    controller: _text,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 8000,
                    buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                        null,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    style: type.body,
                    cursorColor: t.accent,
                    decoration: InputDecoration(
                      hintText: busy ? w.steerHint : w.askHint,
                      hintMaxLines: 1,
                      hintStyle: type.body.copyWith(color: t.fgMuted),
                      filled: false,
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      border: none,
                      enabledBorder: none,
                      focusedBorder: none,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Space.x2),
            _RoundButton(
              key: Key(stops ? 'ask-stop' : 'ask-send'),
              icon: stops ? Icons.stop_rounded : Icons.arrow_upward_rounded,
              label: stops ? w.stop : w.send,
              filled: !empty,
              onPressed: stops
                  ? widget.agent.stop
                  : empty
                  ? null
                  : _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onPressed,
      haptic: Haptic.light,
      overlay: false,
      pressedScale: 0.92,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: SizedBox.square(
        dimension: Targets.min,
        child: Center(
          child: AnimatedContainer(
            duration: Motion.of(context, Motion.small),
            curve: Motion.enter,
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? t.accent : t.inkFill,
              border: filled || onPressed == null
                  ? null
                  : Border.all(color: t.border, width: 1),
            ),
            child: Icon(
              icon,
              size: 22,
              color: filled
                  ? t.accentInk
                  : onPressed == null
                  ? t.fgFaint
                  : t.fg,
            ),
          ),
        ),
      ),
    );
  }
}
