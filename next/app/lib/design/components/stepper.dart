/// A number with round − and + buttons of 56 px: the weight and the reps of a set. A long
/// press repeats every 90 ms after 400 ms; tapping the number opens the number pad.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'big_num.dart';
import 'pressable.dart';

class FittinStepper extends StatelessWidget {
  const FittinStepper({
    super.key,
    required this.value,
    this.unit,
    this.size = NumSize.hero,
    this.onMinus,
    this.onPlus,
    this.onTapValue,
    required this.minusLabel,
    required this.plusLabel,
    this.valueLabel,
    this.prefix,
    this.dim = false,
  });

  final String value;
  final String? unit;
  final NumSize size;

  /// Null when the value cannot go lower (or higher): the button is then disabled.
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback? onTapValue;

  /// What the buttons do, for screen readers: "2.5 kg less".
  final String minusLabel;
  final String plusLabel;

  /// What tapping the number does: "Type the weight".
  final String? valueLabel;

  /// Before the number in the number's colour, dimmer: "×" for reps.
  final String? prefix;

  /// The value is only what the plan asks for ("5+"), nothing chosen yet: quieter.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final ink = dim ? t.fgMuted : null;
    Widget number = BigNum(
      value,
      unit: unit,
      size: size,
      color: ink,
      roll: true,
      align: Alignment.center,
    );
    if (prefix != null) {
      final style = size == NumSize.hero ? type.numHero : type.numStat;
      number = FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${prefix!} ',
              style: style.copyWith(color: t.fgMuted, fontSize: style.fontSize! * 0.6),
            ),
            BigNum(value, unit: unit, size: size, color: ink, roll: true, fit: false),
          ],
        ),
      );
    }
    return SizedBox(
      height: size == NumSize.hero ? 72 : Targets.gym,
      child: Row(
        children: [
          StepButton(icon: Icons.remove_rounded, label: minusLabel, onStep: onMinus),
          Expanded(
            child: Pressable(
              onTap: onTapValue,
              overlay: false,
              pressedScale: 0.97,
              semanticLabel: valueLabel == null ? null : '$valueLabel: $value ${unit ?? ''}',
              excludeChildSemantics: valueLabel != null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.x2),
                child: Center(child: number),
              ),
            ),
          ),
          StepButton(icon: Icons.add_rounded, label: plusLabel, onStep: onPlus),
        ],
      ),
    );
  }
}

/// One pill with − and + at its ends and what they change between them ("± 2.5 kg", "reps"):
/// two of these fit beside each other. The number itself stands elsewhere.
class StepPill extends StatelessWidget {
  const StepPill({
    super.key,
    required this.label,
    this.short,
    this.onMinus,
    this.onPlus,
    required this.minusLabel,
    required this.plusLabel,
  });

  final String label;

  /// Instead of [label] where that would be too small to read: "± 2.5".
  final String? short;

  /// The smallest text on the pill, in px.
  static const double smallest = 11;

  /// Null when the value cannot go lower (or higher): that end is then disabled.
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final String minusLabel;
  final String plusLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: Targets.gym,
      // Over the buttons, so that their touch areas are as high as the pill.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: t.border, width: hairline(context)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StepButton(
                icon: Icons.remove_rounded,
                label: minusLabel,
                onStep: onMinus,
                outlined: false,
              ),
              StepButton(
                icon: Icons.add_rounded,
                label: plusLabel,
                onStep: onPlus,
                outlined: false,
              ),
            ],
          ),
          // Between the two signs, not the two buttons: on a narrow phone these leave 12 px.
          Positioned.fill(
            left: 42,
            right: 42,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (context, box) => Center(
                    child: FittedBox(fit: BoxFit.scaleDown, child: _label(context, box.maxWidth)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [label], or [short] where the whole of it would shrink below [smallest].
  Widget _label(BuildContext context, double room) {
    final type = context.type;
    final style = type.label.copyWith(
      color: context.tokens.fgMuted,
      fontFeatures: type.numInline.fontFeatures,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final size = scaler.scale(style.fontSize!) * math.min(1, room / painter.width);
    painter.dispose();
    return Text(size < smallest ? short ?? label : label, maxLines: 1, style: style);
  }
}

/// A round 56 px button that repeats while held.
class StepButton extends StatefulWidget {
  const StepButton({
    super.key,
    required this.icon,
    required this.label,
    this.onStep,
    this.size = Targets.gym,
    this.outlined = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onStep;
  final double size;

  /// The ring around it; off inside a [StepPill], which has a line of its own.
  final bool outlined;

  @override
  State<StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<StepButton> {
  Timer? _delay;
  Timer? _repeat;
  bool _down = false;
  bool _repeated = false;

  void _step() {
    HapticFeedback.selectionClick();
    widget.onStep?.call();
  }

  void _start() {
    setState(() => _down = true);
    _repeated = false;
    _delay = Timer(const Duration(milliseconds: 400), () {
      _repeated = true;
      _step();
      _repeat = Timer.periodic(const Duration(milliseconds: 90), (_) {
        if (widget.onStep == null) {
          _stop();
        } else {
          _step();
        }
      });
    });
  }

  void _stop({bool tap = false}) {
    _delay?.cancel();
    _repeat?.cancel();
    _delay = _repeat = null;
    if (tap && !_repeated) _step();
    if (mounted && _down) setState(() => _down = false);
  }

  @override
  void dispose() {
    _delay?.cancel();
    _repeat?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = widget.onStep != null;
    final duration = Motion.of(context, Motion.press);
    final down = enabled && (_down || PressPreview.of(context));
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      onTap: enabled ? _step : null,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.label,
        excludeFromSemantics: true,
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: GestureDetector(
            excludeFromSemantics: true,
            onTapDown: enabled ? (_) => _start() : null,
            onTapUp: enabled ? (_) => _stop(tap: true) : null,
            onTapCancel: _stop,
            child: AnimatedScale(
              scale: down ? 0.93 : 1,
              duration: duration,
              curve: Motion.enter,
              child: AnimatedContainer(
                duration: duration,
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: down ? t.pressedOverlay : t.pressedOverlay.withValues(alpha: 0),
                  border: widget.outlined
                      ? Border.all(color: enabled ? t.border : t.borderSubtle, width: 1)
                      : null,
                ),
                child: Icon(
                  widget.icon,
                  size: widget.outlined ? 26 : 24,
                  color: enabled ? t.fg : t.fgFaint,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
