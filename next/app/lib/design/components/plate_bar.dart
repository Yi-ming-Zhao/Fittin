/// The barbell seen from the front with its plates (1.6 `_BarbellGraphic` in
/// `active_session_screen.dart`, made a painter): Olympic colours for kg, grey for lb,
/// plates sized by weight with a soft bevel, collar, sleeve and knurl marks, and a
/// caption "Per side 20 · 15 · 2.5". It draws what the core's [Plates] says and computes
/// nothing.
///
/// As in 1.6 the bar spans the width: sleeve ends and collars stay near the ends and the
/// plates fill inward to the shoulders, so a light load still looks like a loaded bar.
/// Plates keep their height on any screen; a load too wide for it gets thinner plates.
/// New plates slide on from the collar and the shoulders move to make room.
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:fittin_api/fittin_api.dart' show Plates, PlateCount, WeightUnitKg;
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../palettes.dart';
import '../theme_scope.dart';
import '../tokens.dart';

class PlateBar extends StatefulWidget {
  const PlateBar({super.key, required this.plates, this.compact = false, this.caption = true});

  final Plates plates;

  /// 64 px instead of 96, for lists.
  final bool compact;
  final bool caption;

  /// The height of the drawing (the caption is below it).
  double get height => compact ? 64 : 96;

  @override
  State<PlateBar> createState() => _PlateBarState();
}

class _PlateBarState extends State<PlateBar> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this, duration: Motion.card, value: 1);

  /// Plates from the inside out that were already on before the last change.
  int _kept = 0;

  /// The plates before the last change, for the shoulders to move from.
  List<double> _before = const [];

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
    _before = before;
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
    final flat = _flat(plates);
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
              builder: (context, _) {
                final done = _slide.value >= 1;
                return CustomPaint(
                  painter: _BarPainter(
                    plates: flat,
                    before: done ? flat : _before,
                    kg: kg,
                    bothSides: plates.bothSides,
                    kept: done ? 1 << 20 : _kept,
                    progress: done ? 1 : Motion.enter.transform(_slide.value),
                    labelStyle: type.label,
                  ),
                );
              },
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
  const _PlateSpec(this.height, this.thickness, this.color, this.label, {required this.named});

  /// At a drawing 96 px tall.
  final double height, thickness;
  final Color color, label;

  /// Big enough to carry its weight written on it (10 kg and up, 25 lb and up).
  final bool named;
}

/// Plate sizes in a drawing 96 px tall: the diameters of real plates (450 mm for 20 and
/// 25 kg, then 400, 325, 228, 190, 160) as 72, 62, 52, 40, 32 and 26 px, thickness by
/// weight. lb plates take the size of the kg plate they stand in for (45 lb ≈ 20 kg).
_PlateSpec _spec(double weight, {required bool kg}) {
  if (!kg) {
    final height = switch (weight) {
      >= 45 => 72.0,
      >= 35 => 62.0,
      >= 25 => 52.0,
      >= 10 => 40.0,
      >= 5 => 32.0,
      _ => 26.0,
    };
    final thickness = switch (weight) {
      >= 55 => 12.0,
      >= 45 => 11.0,
      >= 35 => 10.0,
      >= 25 => 8.0,
      >= 10 => 6.0,
      >= 5 => 5.0,
      _ => 4.0,
    };
    return _PlateSpec(
      height,
      thickness,
      OlympicEquipmentPalette.changePlate,
      OlympicEquipmentPalette.labelDark,
      named: weight >= 25,
    );
  }
  final height = switch (weight) {
    >= 20 => 72.0,
    >= 15 => 62.0,
    >= 10 => 52.0,
    >= 5 => 40.0,
    >= 2.5 => 32.0,
    _ => 26.0,
  };
  final thickness = switch (weight) {
    >= 25 => 12.0,
    >= 20 => 11.0,
    >= 15 => 10.0,
    >= 10 => 8.0,
    >= 5 => 6.0,
    >= 2.5 => 5.0,
    _ => 4.0,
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
  // Ink on the yellow, white and chrome plates; white on the others.
  final inked = weight == 15 || weight == 5 || weight <= 1.25;
  return _PlateSpec(
    height,
    thickness,
    color,
    inked ? OlympicEquipmentPalette.labelDark : OlympicEquipmentPalette.labelLight,
    named: weight >= 10,
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.plates,
    required this.before,
    required this.kg,
    required this.bothSides,
    required this.kept,
    required this.progress,
    required this.labelStyle,
  });

  final List<double> plates, before;
  final bool kg, bothSides;
  final int kept;
  final double progress;
  final TextStyle labelStyle;

  static const _white = OlympicEquipmentPalette.labelLight;
  static const _dark = OlympicEquipmentPalette.labelDark;

  // The hardware, in a drawing 96 px tall (1.6's sizes at its largest scale).
  static const _stub = 24.0, _stubMin = 10.0;
  static const _collarW = 11.0, _collarH = 50.0;
  static const _shoulderW = 8.0, _shoulderH = 54.0;
  static const _margin = 2.7, _gap = 1.1;
  static const _shaft = 4.5, _sleeve = 9.5, _mark = 13.5;
  static const _labelSize = 9.0;

  /// The width of a group of plates at thickness scale [thin], 96 px units.
  static double _group(List<_PlateSpec> specs, double thin) =>
      specs.fold(0.0, (sum, spec) => sum + (spec.thickness + 2 * _gap) * thin);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / 96;
    final width = size.width / k; // in 96 px units from here on
    final sides = bothSides ? 2 : 1;
    final specs = [for (final w in plates) _spec(w, kg: kg)];
    final old = [for (final w in before) _spec(w, kg: kg)];
    final fixed = 2 * _margin + _collarW + 2 * _margin + _shoulderW;
    // The middle keeps at least a quarter of the bar (a one-sided bar: a third).
    final minCenter = width * (bothSides ? 0.25 : 0.34);
    final wide = math.max(_group(specs, 1), _group(old, 1));
    // Too wide a load: first the sleeve ends get shorter, then the plates thinner.
    final room = (width - minCenter) / sides - fixed;
    final stub = (room - wide).clamp(_stubMin, _stub);
    final thin = wide <= 0 ? 1.0 : ((room - stub) / wide).clamp(0.35, 1.0);
    final need = minCenter + sides * (fixed + stub + wide * thin);
    final fit = math.min(1.0, width / need);
    final group = lerpDouble(_group(old, thin), _group(specs, thin), progress)!;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(k * fit);
    canvas.translate(-width / 2 / fit, 0);
    final total = width / fit;

    // Where each side's shoulder is, from the ends inward.
    double shoulderInner(double end, double dir) =>
        end - dir * (stub + 2 * _margin + _collarW + group + 2 * _margin + _shoulderW);

    // The shaft behind everything, then the knurl marks between the shoulders.
    _pill(canvas, Rect.fromLTRB(bothSides ? 3 : 0, -_shaft / 2, total - 3, _shaft / 2), const [
      OlympicEquipmentPalette.shaftDark,
      OlympicEquipmentPalette.shaftLight,
      OlympicEquipmentPalette.shaftDark,
    ]);
    if (bothSides) _marks(canvas, shoulderInner(0, -1), shoulderInner(total, 1));

    void side(double end, double dir) {
      final inner = shoulderInner(end, dir);
      final shoulder = inner + dir * (_margin + _shoulderW / 2);
      final platesFrom = inner + dir * (2 * _margin + _shoulderW);
      // The sleeve, from the shoulder to the end; the plates sit on it.
      _pill(
        canvas,
        Rect.fromLTRB(
          math.min(platesFrom, end),
          -_sleeve / 2,
          math.max(platesFrom, end),
          _sleeve / 2,
        ),
        const [
          OlympicEquipmentPalette.shaftMid,
          OlympicEquipmentPalette.sleeveLight,
          OlympicEquipmentPalette.sleeveDark,
        ],
        edge: true,
      );
      _box(
        canvas,
        Rect.fromCenter(center: Offset(shoulder, 0), width: _shoulderW, height: _shoulderH),
        OlympicEquipmentPalette.collar,
      );
      var x = platesFrom;
      for (var i = 0; i < specs.length; i++) {
        final spec = specs[i];
        final w = spec.thickness * thin;
        x += dir * _gap * thin;
        final fresh = i >= kept;
        final shift = fresh ? (1 - progress) * dir * 14 : 0.0;
        final left = dir > 0 ? x : x - w;
        _plate(
          canvas,
          Rect.fromLTWH(left + shift, -spec.height / 2, w, spec.height),
          spec,
          plates[i],
          fresh ? progress : 1.0,
          label: k >= 0.9,
        );
        x += dir * (w + _gap * thin);
      }
      // The collar after the last plate, drawn over plates still sliding on.
      final collar = end - dir * (stub + _margin + _collarW / 2);
      _gradientBox(
        canvas,
        Rect.fromCenter(center: Offset(collar, 0), width: _collarW, height: _collarH),
        const [
          OlympicEquipmentPalette.shaftMid,
          OlympicEquipmentPalette.sleeveLight,
          OlympicEquipmentPalette.sleeveDark,
        ],
      );
    }

    if (bothSides) side(0, -1);
    side(total, 1);
    canvas.restore();
  }

  /// 1.6's knurl marks: the centre line and two pairs, as parts of the span between
  /// the shoulders.
  void _marks(Canvas canvas, double left, double right) {
    final paint = Paint();
    final mid = (left + right) / 2, half = (right - left) / 2;
    for (final (at, opacity, w) in const [
      (-0.58, 0.28, 1.35),
      (0.58, 0.28, 1.35),
      (0.0, 0.42, 1.75),
      (-0.28, 0.12, 0.95),
      (0.28, 0.12, 0.95),
    ]) {
      paint.color = _white.withValues(alpha: opacity);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(mid + at * half, 0), width: w, height: _mark),
        paint,
      );
    }
  }

  void _plate(
    Canvas canvas,
    Rect rect,
    _PlateSpec spec,
    double weight,
    double opacity, {
    required bool label,
  }) {
    if (opacity <= 0) return;
    final radius = Radius.circular((rect.width * 0.22).clamp(1.5, 3));
    final rrect = RRect.fromRectAndRadius(rect, radius);
    if (opacity < 1) {
      canvas.saveLayer(rect.inflate(6), Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    }
    // Shadow, then the bevelled face, then the hairline and the highlight.
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()
        ..color = _dark.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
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
      Rect.fromLTWH(rect.left + rect.width * 0.16, rect.top + 3, 1, rect.height - 6),
      Paint()..color = _white.withValues(alpha: 0.2),
    );
    // The weight, turned, on plates of 10 kg and up when the plate is thick enough.
    if (label && spec.named && rect.width >= _labelSize * 0.8) {
      final painter = TextPainter(
        text: TextSpan(
          text: _number(weight),
          style: labelStyle.copyWith(
            color: spec.label,
            fontSize: _labelSize,
            height: 1,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
            fontFeatures: const [FontFeature.tabularFigures()],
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
      RRect.fromRectAndRadius(rect, const Radius.circular(2.5)),
      Paint()..color = color,
    );
  }

  void _gradientBox(Canvas canvas, Rect rect, List<Color> colors) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(2.5));
    canvas.drawRRect(rrect, Paint()..shader = LinearGradient(colors: colors).createShader(rect));
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _white.withValues(alpha: 0.2),
    );
  }

  /// A rounded rod lit from above.
  void _pill(Canvas canvas, Rect rect, List<Color> colors, {bool edge = false}) {
    if (rect.width <= 0) return;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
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
      old.labelStyle != labelStyle ||
      !_same(old.plates, plates) ||
      !_same(old.before, before);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
