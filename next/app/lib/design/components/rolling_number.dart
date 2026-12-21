/// A number whose digits roll vertically when it changes (220 ms), each digit in a slot
/// of the same width so the number never jumps sideways, even in fonts without tabular
/// figures (Fraunces, Instrument Serif).
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

class RollingNumber extends StatelessWidget {
  const RollingNumber(this.text, {super.key, required this.style, this.semanticsLabel});

  final String text;
  final TextStyle style;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final digit = painter.width;
    painter.dispose();
    final chars = text.split('');
    // Slots are keyed from the right, so 99 → 100 rolls the ones and tens in place.
    return Semantics(
      label: semanticsLabel ?? text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (var i = 0; i < chars.length; i++)
            _Slot(
              key: ValueKey(chars.length - i),
              char: chars[i],
              style: style,
              width: _isDigit(chars[i]) ? digit : null,
            ),
        ],
      ),
    );
  }

  static bool _isDigit(String char) => char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;
}

class _Slot extends StatefulWidget {
  const _Slot({super.key, required this.char, required this.style, this.width});

  final String char;
  final TextStyle style;
  final double? width;

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: Motion.small, value: 1);
  String? _old;
  bool _up = true;

  @override
  void didUpdateWidget(_Slot old) {
    super.didUpdateWidget(old);
    if (old.char != widget.char) {
      _old = old.char;
      final a = int.tryParse(old.char), b = int.tryParse(widget.char);
      _up = a == null || b == null || b >= a;
      _controller.duration = Motion.of(context, Motion.small);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _text(String char) =>
      Text(char, style: widget.style, textAlign: TextAlign.center, maxLines: 1, softWrap: false);

  @override
  Widget build(BuildContext context) {
    final glyph = _text(widget.char);
    final slot = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Motion.enter.transform(_controller.value);
        if (t >= 1 || _old == null) return glyph;
        final dir = _up ? 1.0 : -1.0;
        return ClipRect(
          child: Stack(
            children: [
              FractionalTranslation(
                translation: Offset(0, -dir * t),
                child: Opacity(opacity: 1 - t, child: _text(_old!)),
              ),
              FractionalTranslation(
                translation: Offset(0, dir * (1 - t)),
                child: Opacity(opacity: t, child: glyph),
              ),
            ],
          ),
        );
      },
    );
    if (widget.width == null) return slot;
    return SizedBox(
      width: widget.width,
      child: Center(widthFactor: 1, child: slot),
    );
  }
}
