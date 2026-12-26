/// One plate seen from the front, in its Olympic colour and about its real size next to the
/// others, with its weight on it: how a lifter picks the plates a gym has.
library;

import 'package:material_ui/material_ui.dart';

import '../palettes.dart';
import '../theme_scope.dart';
import '../tokens.dart';

class PlateDisc extends StatelessWidget {
  const PlateDisc({
    super.key,
    required this.weight,
    required this.kg,
    required this.label,
    this.size = 64,
    this.missing = false,
  });

  final double weight;
  final bool kg;

  /// The weight as text, without the unit.
  final String label;

  /// The diameter of the largest plate. Small plates are drawn smaller.
  final double size;

  /// The gym has none: only an outline.
  final bool missing;

  /// The share of the largest diameter: a 5 kg plate is half as wide as a 20 kg one, but a
  /// weight must still be readable on the smallest.
  static double scale(double weight, {required bool kg}) {
    final kilos = kg ? weight : weight / 2.2;
    return switch (kilos) {
      >= 19 => 1,
      >= 14 => 0.92,
      >= 9 => 0.84,
      >= 4.5 => 0.74,
      >= 2.2 => 0.66,
      _ => 0.58,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final own = size * scale(weight, kg: kg);
    final (color, ink) = OlympicEquipmentPalette.plate(weight, kg: kg);
    final text = Text(
      label,
      maxLines: 1,
      // Part of a drawing: it does not grow with the text of the app.
      textScaler: TextScaler.noScaling,
      style: type
          .numberAt(own * (label.length > 3 ? 0.25 : 0.3), weight: FontWeight.w600)
          .copyWith(color: missing ? t.fgFaint : ink, height: 1, letterSpacing: -0.2),
    );
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: missing
            ? Container(
                width: own,
                height: own,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: t.border, width: hairline(context)),
                ),
                child: text,
              )
            : CustomPaint(
                size: Size.square(own),
                painter: _DiscPainter(color, ink),
                child: SizedBox.square(
                  dimension: own,
                  // Below the hole for the bar.
                  child: Align(alignment: const Alignment(0, 0.68), child: text),
                ),
              ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  _DiscPainter(this.color, this.ink);

  final Color color, ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    Color light(double by) => Color.lerp(color, const Color(0xFFFFFFFF), by)!;
    Color dark(double by) => Color.lerp(color, const Color(0xFF000000), by)!;
    final whole = Rect.fromCircle(center: center, radius: radius);
    canvas
      // The rim catches the light from above.
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [light(0.22), color, dark(0.28)],
          ).createShader(whole),
      )
      // The face lies a little deeper.
      ..drawCircle(
        center,
        radius * 0.86,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [dark(0.16), color, light(0.06)],
          ).createShader(whole),
      )
      // The steel hub and the hole.
      ..drawCircle(
        center.translate(0, -radius * 0.14),
        radius * 0.25,
        Paint()..color = OlympicEquipmentPalette.sleeveLight,
      )
      ..drawCircle(
        center.translate(0, -radius * 0.14),
        radius * 0.17,
        Paint()..color = const Color(0xFF1B1C1E),
      );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.color != color || old.ink != ink;
}
