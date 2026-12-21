/// The barbell seen from the front with its plates (1.6 `_BarbellGraphic` in
/// `active_session_screen.dart`, made a painter): Olympic colours for kg, grey for lb,
/// plates sized by weight with a soft bevel, collar, sleeve and shaft, and a caption
/// "Per side 20 · 15 · 2.5". It draws what the core's [Plates] says and computes nothing.
/// New plates slide on from the sleeve end.
library;

import 'dart:math' as math;

import 'package:fittin_api/fittin_api.dart' show Plates, PlateCount, WeightUnitKg;
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../palettes.dart';
import '../theme_scope.dart';
import '../tokens.dart';

class PlateBar extends StatefulWidget {
  const PlateBar({super.key, required this.plates, this.height = 88, this.caption = true});

  final Plates plates;

  /// The height of the drawing (the caption is below it).
  final double height;
  final bool caption;

  @override
  State<PlateBar> createState() => _PlateBarState();
}

class _PlateBarState extends State<PlateBar> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this, duration: Motion.card, value: 1);

  /// Plates from the inside out that were already on before the last change.
  int _kept = 0;

  @override
  void didUpdateWidget(PlateBar old) {
    super.didUpdateWidget(old);
    final before = _flat(old.plates), after = _flat(widget.plates);
    var same = 0;
    while (same < before.length && same < after.length && before[same] == after[same]) {
      same++;
    }
    if (same == after.length && before.length == after.length) return;
    _kept = same;
    _slide.duration = Motion.of(context, Motion.card);
    _slide.forward(from: 0);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final plates = widget.plates;
    final kg = plates.bar.unit is WeightUnitKg;
    final unit = kg ? 'kg' : 'lb';
    final caption = plates.perSide.isEmpty
        ? '${s.t('emptyBar')} · ${_number(plates.bar.value)} $unit'
        : '${s.t(plates.bothSides ? 'perSideShort' : 'onTheBar')} ${plates.perSide.map(_count).join(' · ')}';
    final semantic = plates.perSide.isEmpty
        ? caption
        : '$caption $unit, ${s.t('barLabel', {'w': '${_number(plates.bar.value)} $unit'})}';
    return Semantics(
      image: true,
      label: semantic,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: widget.height,
            child: AnimatedBuilder(
              animation: _slide,
              builder: (context, _) => CustomPaint(
                painter: _BarPainter(
                  plates: _flat(plates),
                  kg: kg,
                  bothSides: plates.bothSides,
                  kept: _slide.value >= 1 ? 1 << 20 : _kept,
                  progress: Motion.enter.transform(_slide.value),
                  labelStyle: type.label,
                ),
              ),
            ),
          ),
          if (widget.caption) ...[
            const SizedBox(height: Space.x2),
            Text(
              caption,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.label.copyWith(
                color: t.fgMuted,
                fontFeatures: type.numInline.fontFeatures,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// One weight per plate, heaviest (innermost) first.
  static List<double> _flat(Plates plates) => [
    for (final count in plates.perSide)
      for (var i = 0; i < count.count; i++) count.plate.value,
  ]..sort((a, b) => b.compareTo(a));

  static String _count(PlateCount count) => count.count == 1
      ? _number(count.plate.value)
      : '${_number(count.plate.value)} × ${count.count}';
}

String _number(double value) {
  if (value == value.roundToDouble()) return '${value.round()}';
  final text = value.toStringAsFixed(2);
  return text.endsWith('0') ? text.substring(0, text.length - 1) : text;
}

class _PlateSpec {
  const _PlateSpec(this.height, this.width, this.color, this.label);

  final double height, width;
  final Color color, label;
}

/// 1.6 `_plateVisualSpec`, unchanged: diameters of real plates, widths by weight.
_PlateSpec _spec(double weight, {required bool kg, required double maxHeight}) {
  final widthScale = (maxHeight / 56).clamp(0.62, 1.4);
  final minimum = (maxHeight * 0.34).clamp(0.0, maxHeight);
  if (!kg) {
    final diameter = switch (weight) {
      >= 45 => 450.0,
      >= 35 => 400.0,
      >= 25 => 325.0,
      >= 10 => 228.0,
      >= 5 => 190.0,
      _ => 160.0,
    };
    final width = switch (weight) {
      >= 45 => 12.0,
      >= 35 => 10.0,
      >= 25 => 9.0,
      >= 10 => 7.0,
      >= 5 => 6.0,
      _ => 5.0,
    };
    return _PlateSpec(
      (maxHeight * diameter / 450).clamp(minimum, maxHeight),
      width * widthScale,
      OlympicEquipmentPalette.changePlate,
      OlympicEquipmentPalette.labelDark,
    );
  }
  final diameter = switch (weight) {
    >= 20 => 450.0,
    >= 15 => 400.0,
    >= 10 => 325.0,
    >= 5 => 228.0,
    >= 2.5 => 190.0,
    _ => 160.0,
  };
  final width = switch (weight) {
    >= 25 => 12.0,
    >= 20 => 10.0,
    >= 15 => 9.0,
    >= 10 => 8.0,
    >= 5 => 7.0,
    >= 2.5 => 6.0,
    _ => 5.0,
  };
  final color = switch (weight) {
    25 => OlympicEquipmentPalette.plate25,
    20 => OlympicEquipmentPalette.plate20,
    15 => OlympicEquipmentPalette.plate15,
    10 => OlympicEquipmentPalette.plate10,
    5 => OlympicEquipmentPalette.plate5,
    2.5 => OlympicEquipmentPalette.plate2_5,
    _ => OlympicEquipmentPalette.plateNeutral,
  };
  final dark = weight == 15 || weight == 5 || weight <= 1.25;
  return _PlateSpec(
    (maxHeight * diameter / 450).clamp(minimum, maxHeight),
    width * widthScale,
    color,
    dark ? OlympicEquipmentPalette.labelDark : OlympicEquipmentPalette.labelLight,
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.plates,
    required this.kg,
    required this.bothSides,
    required this.kept,
    required this.progress,
    required this.labelStyle,
  });

  final List<double> plates;
  final bool kg, bothSides;
  final int kept;
  final double progress;
  final TextStyle labelStyle;

  static const _white = OlympicEquipmentPalette.labelLight;
  static const _dark = OlympicEquipmentPalette.labelDark;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final s = (h / 58).clamp(0.62, 1.35);
    final specs = [for (final w in plates) _spec(w, kg: kg, maxHeight: h * 0.88)];
    final groupWidth = specs.fold<double>(0, (sum, spec) => sum + spec.width + 1.6 * s);
    final sleeve = 18 * s, collar = 12 * s, shoulder = 10 * s;
    // Room for the heaviest load of the bar's sleeve, so the bar does not grow as
    // plates go on: at least what is on now.
    final hardware = sleeve + collar + math.max(groupWidth, 70 * s) + shoulder;
    final minCenter = h * 2.4;
    final sides = bothSides ? 2 : 1;
    final center = bothSides ? math.max(size.width - hardware * sides, minCenter) : h * 0.9;
    final total = center + hardware * sides;
    final fit = math.min(1.0, size.width / total);

    canvas.save();
    canvas.translate(size.width / 2, h / 2);
    canvas.scale(fit);
    canvas.translate(-total / 2, 0);

    // The whole shaft behind everything.
    _pill(canvas, Rect.fromLTRB(3 * s, -1.75 * s, total - 3 * s, 1.75 * s), const [
      OlympicEquipmentPalette.shaftDark,
      OlympicEquipmentPalette.shaftLight,
      OlympicEquipmentPalette.shaftDark,
    ], vertical: true);

    void side(double innerX, double dir) {
      // Shoulder (the sleeve's stop), then plates heaviest first, collar, sleeve end.
      var x = innerX;
      final shoulderW = 6 * s;
      // The sleeve runs from the shoulder to the end; the plates sit on it.
      final sleeveStart = innerX + dir * (2 * s + shoulderW);
      final end = dir > 0 ? total : 0.0;
      _pill(
        canvas,
        dir > 0
            ? Rect.fromLTRB(sleeveStart, -3.5 * s, end, 3.5 * s)
            : Rect.fromLTRB(end, -3.5 * s, sleeveStart, 3.5 * s),
        const [
          OlympicEquipmentPalette.shaftMid,
          OlympicEquipmentPalette.sleeveLight,
          OlympicEquipmentPalette.sleeveDark,
        ],
        vertical: true,
        edge: true,
      );
      x += dir * 2 * s;
      _box(
        canvas,
        Rect.fromCenter(
          center: Offset(x + dir * shoulderW / 2, 0),
          width: shoulderW,
          height: h * 0.56,
        ),
        OlympicEquipmentPalette.collar,
      );
      x += dir * (shoulderW + 2 * s);
      for (var i = 0; i < specs.length; i++) {
        final spec = specs[i];
        x += dir * 0.8 * s;
        final fresh = i >= kept;
        final shift = fresh ? (1 - progress) * dir * 34 * s : 0.0;
        final opacity = fresh ? progress : 1.0;
        final left = dir > 0 ? x : x - spec.width;
        _plate(
          canvas,
          Rect.fromLTWH(left + shift, -spec.height / 2, spec.width, spec.height),
          spec,
          plates[i],
          s,
          opacity,
        );
        x += dir * (spec.width + 0.8 * s);
      }
      final collarW = 8 * s;
      x += dir * 2 * s;
      final collarRect = Rect.fromCenter(
        center: Offset(x + dir * collarW / 2, 0),
        width: collarW,
        height: h * 0.52,
      );
      _gradientBox(canvas, collarRect, const [
        OlympicEquipmentPalette.shaftMid,
        OlympicEquipmentPalette.sleeveLight,
        OlympicEquipmentPalette.sleeveDark,
      ]);
    }

    if (bothSides) {
      final leftInner = hardware;
      final rightInner = hardware + center;
      _centerMarks(canvas, leftInner, center, s);
      side(leftInner, -1);
      side(rightInner, 1);
    } else {
      side(center, 1);
    }
    canvas.restore();
  }

  void _centerMarks(Canvas canvas, double left, double width, double s) {
    final paint = Paint();
    for (final (at, opacity, w) in const [
      (-0.58, 0.28, 1.0),
      (0.58, 0.28, 1.0),
      (0.0, 0.42, 1.3),
      (-0.28, 0.12, 0.7),
      (0.28, 0.12, 0.7),
    ]) {
      paint.color = _white.withValues(alpha: opacity);
      final x = left + width / 2 + at * width / 2;
      canvas.drawRect(Rect.fromCenter(center: Offset(x, 0), width: w * s, height: 10 * s), paint);
    }
  }

  void _plate(Canvas canvas, Rect rect, _PlateSpec spec, double weight, double s, double opacity) {
    if (opacity <= 0) return;
    final radius = Radius.circular((spec.width * 0.22).clamp(1.5, 3));
    final rrect = RRect.fromRectAndRadius(rect, radius);
    if (opacity < 1) {
      canvas.saveLayer(rect.inflate(6 * s), Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    }
    // Shadow, then the bevelled face, then the hairline and the highlight.
    canvas.drawRRect(
      rrect.shift(Offset(0, 1.5 * s)),
      Paint()
        ..color = _dark.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.5 * s),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(spec.color, _white, 0.14)!,
            spec.color,
            Color.lerp(spec.color, _dark, 0.2)!,
          ],
        ).createShader(rect),
    );
    // A soft vertical bevel: lighter at the top edge, darker at the bottom.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _white.withValues(alpha: 0.10),
            _white.withValues(alpha: 0),
            _dark.withValues(alpha: 0.16),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect.deflate(0.35),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = _white.withValues(alpha: 0.18),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + spec.width * 0.16, rect.top + 2 * s, 0.8 * s, rect.height - 4 * s),
      Paint()..color = _white.withValues(alpha: 0.2),
    );
    // The weight, turned, when it fits.
    final fontSize = 6.5 * s;
    if (spec.width >= fontSize * 1.05 && rect.height > fontSize * 3.2) {
      final painter = TextPainter(
        text: TextSpan(
          text: _number(weight),
          style: labelStyle.copyWith(
            color: spec.label,
            fontSize: fontSize,
            height: 1,
            fontWeight: FontWeight.w800,
            fontVariations: null,
            letterSpacing: 0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(-math.pi / 2);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
      painter.dispose();
    }
    if (opacity < 1) canvas.restore();
  }

  void _box(Canvas canvas, Rect rect, Color color) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(2)),
      Paint()..color = color,
    );
  }

  void _gradientBox(Canvas canvas, Rect rect, List<Color> colors) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(2));
    canvas.drawRRect(rrect, Paint()..shader = LinearGradient(colors: colors).createShader(rect));
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _white.withValues(alpha: 0.2),
    );
  }

  void _pill(
    Canvas canvas,
    Rect rect,
    List<Color> colors, {
    bool vertical = false,
    bool edge = false,
  }) {
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
          end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: colors,
        ).createShader(rect),
    );
    if (edge) {
      canvas.drawRRect(
        rrect.deflate(0.3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = _white.withValues(alpha: 0.16),
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.progress != progress ||
      old.kept != kept ||
      old.kg != kg ||
      old.bothSides != bothSides ||
      !_same(old.plates, plates);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
