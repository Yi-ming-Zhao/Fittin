/// How hard the set was, on a ruler from 6 to 10 in half steps: tap or drag, and tap the
/// chosen value again to clear it. Its left end, "<6", opens the whole scale. Nothing is
/// chosen at first. An upward or downward swipe that begins on it goes through to the card.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';

const rpeValues = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];

String rpeText(double rpe) => rpe == rpe.roundToDouble() ? '${rpe.round()}' : '$rpe';

/// What an RPE means in reps left, in words: "2 reps left".
String rpeMeaning(Strings s, double rpe) =>
    rpeValues.contains(rpe) ? s.t('rpe${rpeText(rpe).replaceAll('.', '_')}') : s.t('rpeLow');

class RpeRuler extends StatefulWidget {
  const RpeRuler({super.key, required this.value, this.onChanged, this.onMore});

  final double? value;

  /// Null in the callback clears it. A null callback: only to look at.
  final ValueChanged<double?>? onChanged;

  /// Opens the picker with every value from 1 to 10.
  final VoidCallback? onMore;

  static const double height = Targets.gym;

  /// Half the thumb and a little air: where the first and the last stop are.
  static const double _pad = 29;
  static const double _thumb = 46;

  /// The stops: "<6", then 6 to 10.
  static final int _last = rpeValues.length;

  /// Where the stop of [value] is on a ruler [width] wide. Below 6 it is the first one.
  static double centerOf(double value, double width) => _at(rpeValues.indexOf(value) + 1, width);

  static double _at(int stop, double width) => _pad + stop * (width - 2 * _pad) / _last;

  @override
  State<RpeRuler> createState() => _RpeRulerState();
}

class _RpeRulerState extends State<RpeRuler> {
  /// The stop under the finger while it drags.
  int? _stop;

  int _stopAt(double x, double width) =>
      ((x - RpeRuler._pad) / ((width - 2 * RpeRuler._pad) / RpeRuler._last)).round().clamp(
        0,
        RpeRuler._last,
      );

  void _drag(double x, double width) {
    final stop = _stopAt(x, width);
    if (stop == _stop) return;
    HapticFeedback.selectionClick();
    setState(() => _stop = stop);
  }

  void _choose(int stop) {
    if (stop == 0) return widget.onMore?.call();
    final value = rpeValues[stop - 1];
    if (value != widget.value) widget.onChanged?.call(value);
  }

  void _tap(double x, double width) {
    final stop = _stopAt(x, width);
    HapticFeedback.selectionClick();
    if (stop > 0 && widget.value == rpeValues[stop - 1]) return widget.onChanged?.call(null);
    _choose(stop);
  }

  /// One stop on from the value, for a screen reader.
  VoidCallback? _by(int by) {
    final value = widget.value;
    if (widget.onChanged == null) return null;
    final to = value == null ? rpeValues.indexOf(8) : rpeValues.indexOf(value) + by;
    if (to < 0 || to >= rpeValues.length) return null;
    return () => widget.onChanged!(rpeValues[to]);
  }

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final enabled = widget.onChanged != null;
    final value = widget.value;
    final dragged = _stop;
    // What the thumb stands on: the finger's stop, else the value's.
    final stop = dragged ?? (value == null ? null : rpeValues.indexOf(value) + 1);
    final shown = dragged == null
        ? value
        : dragged == 0
        ? null
        : rpeValues[dragged - 1];
    String words(double rpe) => '${rpeText(rpe)}, ${rpeMeaning(s, rpe)}';
    String? next(int by) {
      final at = value == null ? null : rpeValues.indexOf(value) + by;
      if (at == null) return words(8);
      return at < 0 || at >= rpeValues.length ? null : words(rpeValues[at]);
    }

    final up = _by(1), down = value == null ? null : _by(-1);
    return Semantics(
      container: true,
      slider: true,
      enabled: enabled,
      label: 'RPE',
      value: value == null ? s.t('rpeUnset') : words(value),
      increasedValue: up == null ? null : next(1),
      decreasedValue: down == null ? null : next(-1),
      onIncrease: up,
      onDecrease: down,
      onTap: enabled ? widget.onMore : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: enabled ? (at) => _tap(at.localPosition.dx, width) : null,
            onHorizontalDragStart: enabled ? (at) => _drag(at.localPosition.dx, width) : null,
            onHorizontalDragUpdate: enabled ? (at) => _drag(at.localPosition.dx, width) : null,
            onHorizontalDragCancel: () => setState(() => _stop = null),
            onHorizontalDragEnd: (_) {
              final stop = _stop;
              setState(() => _stop = null);
              if (stop != null) _choose(stop);
            },
            child: SizedBox(
              height: RpeRuler.height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RulerPainter(
                        stop: stop,
                        line: t.border,
                        width: hairline(context),
                        tick: enabled ? t.fgMuted : t.fgFaint,
                        filled: t.accent,
                        numbers: type.numberAt(
                          15,
                          weight: FontWeight.w500,
                          color: enabled ? t.fgDim : t.fgFaint,
                        ),
                        scaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                      ),
                    ),
                  ),
                  if (stop != null)
                    AnimatedPositioned(
                      duration: Motion.of(context, Motion.press),
                      curve: Motion.enter,
                      left: RpeRuler._at(stop, width) - RpeRuler._thumb / 2,
                      top: (RpeRuler.height - RpeRuler._thumb) / 2,
                      width: RpeRuler._thumb,
                      height: RpeRuler._thumb,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color.alphaBlend(t.accentDim, t.surfaceSolid),
                          border: Border.all(color: t.accent, width: 1.5),
                        ),
                        child: Center(
                          child: Text(
                            shown == null ? '<6' : rpeText(shown),
                            maxLines: 1,
                            textScaler: TextScaler.noScaling,
                            style: type.numberAt(
                              shown == null ? 15 : 18,
                              weight: FontWeight.w600,
                              color: t.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The pill, a tick for each half step and the whole numbers over theirs. The ticks up to
/// the chosen stop are in the accent.
class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.stop,
    required this.line,
    required this.width,
    required this.tick,
    required this.filled,
    required this.numbers,
    required this.scaler,
  });

  final int? stop;
  final Color line, tick, filled;
  final double width;
  final TextStyle numbers;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = line;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(width / 2),
        Radius.circular(size.height / 2),
      ),
      frame,
    );
    for (var i = 0; i <= RpeRuler._last; i++) {
      final x = RpeRuler._at(i, size.width);
      final whole = i.isOdd;
      final done = stop != null && i <= stop!;
      final length = whole ? 9.0 : 6.0;
      canvas.drawLine(
        Offset(x, size.height - 8),
        Offset(x, size.height - 8 - length),
        Paint()
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..color = done ? filled : tick.withValues(alpha: whole ? 0.75 : 0.45),
      );
      if (!whole && i > 0) continue;
      final text = TextPainter(
        text: TextSpan(
          text: i == 0 ? '<6' : rpeText(rpeValues[i - 1]),
          style: i == 0
              ? numbers.copyWith(fontSize: 13, color: tick)
              : done
              ? numbers.copyWith(color: filled)
              : numbers,
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      text.paint(canvas, Offset(x - text.width / 2, (size.height - 10) / 2 - text.height / 2));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.stop != stop ||
      old.line != line ||
      old.tick != tick ||
      old.filled != filled ||
      old.numbers != numbers ||
      old.scaler != scaler;
}
