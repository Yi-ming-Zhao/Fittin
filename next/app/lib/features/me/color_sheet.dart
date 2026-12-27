/// One colour of a palette: hue, strength and lightness as sliders that show where they
/// lead, the hex value to type, and what the core says about it.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'me_strings.dart';
import 'palette_editor_screen.dart' show checkText;

Future<void> showColorSheet(
  BuildContext context, {
  required String title,
  required Color color,
  required ValueListenable<List<PaletteCheck>> checks,
  required bool Function(PaletteCheck check) about,
  required ValueChanged<Color> onChanged,
}) => showFittinSheet<void>(
  context,
  title: title,
  builder: (_) => _ColorSheet(color: color, checks: checks, about: about, onChanged: onChanged),
);

class _ColorSheet extends StatefulWidget {
  const _ColorSheet({
    required this.color,
    required this.checks,
    required this.about,
    required this.onChanged,
  });

  final Color color;

  /// What the core found, again after every change.
  final ValueListenable<List<PaletteCheck>> checks;

  /// Whether a check is about this colour.
  final bool Function(PaletteCheck check) about;
  final ValueChanged<Color> onChanged;

  @override
  State<_ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends State<_ColorSheet> {
  late HSLColor _color = HSLColor.fromColor(widget.color);
  late final _hex = TextEditingController(text: colorToHex(widget.color));

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _set(HSLColor color, {bool typed = false}) {
    setState(() => _color = color);
    if (!typed) _hex.text = colorToHex(color.toColor());
    widget.onChanged(color.toColor());
  }

  void _typed(String text) {
    final hex = text.startsWith('#') ? text : '#$text';
    if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) return;
    _set(HSLColor.fromColor(parseHexColor(hex)), typed: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 72,
                height: 52,
                decoration: BoxDecoration(
                  color: _color.toColor(),
                  borderRadius: BorderRadius.circular(Radii.inner + 2),
                  border: Border.all(color: t.borderHi, width: hairline(context)),
                ),
              ),
              const SizedBox(width: Space.x3),
              Expanded(
                child: TextField(
                  key: const Key('color-hex'),
                  controller: _hex,
                  style: type.numInline,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')),
                    LengthLimitingTextInputFormatter(7),
                  ],
                  onChanged: _typed,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x4),
          _Track(
            key: const Key('color-hue'),
            label: s.ms('hue'),
            value: _color.hue / 360,
            colors: [
              for (var hue = 0; hue <= 360; hue += 30)
                HSLColor.fromAHSL(1, hue % 360, 0.75, 0.55).toColor(),
            ],
            onChanged: (value) => _set(_color.withHue((value * 360).clamp(0, 359.9))),
          ),
          _Track(
            key: const Key('color-strength'),
            label: s.ms('saturation'),
            value: _color.saturation,
            colors: [_color.withSaturation(0).toColor(), _color.withSaturation(1).toColor()],
            onChanged: (value) => _set(_color.withSaturation(value)),
          ),
          _Track(
            key: const Key('color-light'),
            label: s.ms('lightness'),
            value: _color.lightness,
            colors: [
              for (final light in const [0.0, 0.5, 1.0]) _color.withLightness(light).toColor(),
            ],
            onChanged: (value) => _set(_color.withLightness(value)),
          ),
          const SizedBox(height: Space.x2),
          ValueListenableBuilder(
            valueListenable: widget.checks,
            builder: (context, checks, _) => _Said(
              wrong: [
                for (final check in checks)
                  if (!check.passes && widget.about(check)) check,
              ],
              onFix: (color) => _set(HSLColor.fromColor(parseHexColor(color))),
            ),
          ),
          const SizedBox(height: Space.x4),
          PrimaryButton(
            key: const Key('color-done'),
            label: s.ms('done'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// What the core says about the colour.
class _Said extends StatelessWidget {
  const _Said({required this.wrong, required this.onFix});

  final List<PaletteCheck> wrong;
  final ValueChanged<String> onFix;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    Widget line(IconData icon, Color ink, String text, {Widget? action}) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Targets.min),
      child: Row(
        children: [
          Icon(icon, size: 20, color: ink),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(text, style: type.label.copyWith(color: t.fgDim)),
          ),
          ?action,
        ],
      ),
    );
    if (wrong.isEmpty) return line(Icons.check_rounded, t.success, s.ms('reads'));
    return Column(
      children: [
        for (final check in wrong)
          line(
            Icons.visibility_off_outlined,
            t.warning,
            checkText(s, check),
            action: check.fix == null
                ? null
                : TextAction(
                    key: const Key('color-fix'),
                    label: s.ms('fixIt'),
                    accent: true,
                    onPressed: () => onFix(check.fix!.color),
                  ),
          ),
      ],
    );
  }
}

/// A slider whose track is painted with the colours it goes through.
class _Track extends StatelessWidget {
  const _Track({
    super.key,
    required this.label,
    required this.value,
    required this.colors,
    required this.onChanged,
  });

  final String label;
  final double value;
  final List<Color> colors;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.type.label.copyWith(color: t.fgMuted)),
        SizedBox(
          height: Targets.min,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: LinearGradient(colors: colors),
                  border: Border.all(color: t.border, width: hairline(context)),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: t.fg,
                  thumbShape: const _RingThumb(),
                ),
                child: Slider(
                  value: value.clamp(0, 1),
                  semanticFormatterCallback: (value) => '$label ${(value * 100).round()}%',
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A white ring with a dark edge, seen on every colour.
class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.square(28);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final paint = Paint()..style = PaintingStyle.stroke;
    context.canvas
      ..drawCircle(
        center,
        11,
        paint
          ..color = const Color(0x99000000)
          ..strokeWidth = 6,
      )
      ..drawCircle(
        center,
        11,
        paint
          ..color = const Color(0xFFFFFFFF)
          ..strokeWidth = 3.5,
      );
  }
}
