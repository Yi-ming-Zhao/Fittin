/// Puts the rendered parts together (DESIGN.md §3 `PlateBar`). The camera of the renders is
/// orthographic: a part that moves along the bar only moves on the screen, so every load is
/// exact. All lengths here are millimetres of the real equipment.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../palettes.dart';
import 'equipment_images.dart';
import 'equipment_parts.dart';

/// The letters on equipment: the same in every palette, like the rendered ones.
const equipmentLetters = TextStyle(
  fontFamily: 'Inter',
  fontWeight: FontWeight.w700,
  height: 1,
  leadingDistribution: TextLeadingDistribution.even,
);

/// A plate to draw: its rendered part, and its weight as text when it is a size that was not
/// rendered (a blank plate then carries the text).
@immutable
class DrawnPlate {
  const DrawnPlate._(this.weight, this.unit, this.part, this.diameter, this.thickness, this.paint);

  factory DrawnPlate(double weight, String unit) {
    final key = '$unit${number(weight).replaceAll('.', '_')}';
    final known = EquipmentParts.plates[key];
    if (known != null) {
      return DrawnPlate._(weight, unit, key, known.diameter, known.thickness, _paint(weight, unit));
    }
    // A size nobody makes for competitions: as wide as the next lighter one that is.
    final sizes = [
      for (final MapEntry(key: name, value: size) in EquipmentParts.plates.entries)
        if (name.startsWith(unit)) (double.parse(name.substring(2).replaceAll('_', '.')), size),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final like = sizes.lastWhere((it) => it.$1 <= weight, orElse: () => sizes.first).$2;
    return DrawnPlate._(weight, unit, 'blank_$unit', like.diameter, like.thickness, 'iron');
  }

  final double weight;
  final String unit;
  final String part;
  final double diameter, thickness;

  /// Whose colour the chrome next to it mirrors.
  final String paint;

  bool get blank => part.startsWith('blank');

  static String _paint(double weight, String unit) => unit == 'lb'
      ? 'iron'
      : switch (weight) {
          25 => 'red',
          20 => 'blue',
          15 => 'yellow',
          10 || 50 => 'green',
          5 => 'white',
          2.5 => 'black',
          _ => 'chrome',
        };

  static String number(double value) {
    if (value == value.roundToDouble()) return '${value.round()}';
    final text = value.toStringAsFixed(2);
    return text.endsWith('0') ? text.substring(0, text.length - 1) : text;
  }

  @override
  bool operator ==(Object other) =>
      other is DrawnPlate && other.weight == weight && other.unit == unit;

  @override
  int get hashCode => Object.hash(weight, unit);
}

/// One load, or a step on the way from one load to the next.
@immutable
class SleeveLoad {
  const SleeveLoad(this.plates, {this.before, this.progress = 1});

  /// From the inside out.
  final List<DrawnPlate> plates;

  /// What was on the bar before the last change, while plates still move.
  final List<DrawnPlate>? before;
  final double progress;

  @override
  bool operator ==(Object other) =>
      other is SleeveLoad &&
      other.progress == progress &&
      listEquals(other.plates, plates) &&
      listEquals(other.before, before);

  @override
  int get hashCode => Object.hash(progress, Object.hashAll(plates));
}

/// The sleeve, from the flange outward, and the collar (tool/models/measures.py).
const _sleeve = 433.0, _sleeveR = 25.0, _collar = 70.0, _collarR = 50.0;
const _halfShaft = 655.0, _flange = 12.0;

/// A plate where it is drawn: at `at` mm from the flange, `shown` 0..1.
typedef _Placed = ({DrawnPlate plate, double at, double shown});

/// Where every plate and the collar are, from the inside out.
({List<_Placed> plates, double end}) _place(SleeveLoad load) {
  final p = load.progress;
  final before = p >= 1 ? load.plates : load.before ?? load.plates;
  var kept = 0;
  while (kept < before.length && kept < load.plates.length && before[kept] == load.plates[kept]) {
    kept++;
  }
  // First the old plates come off, then the new ones go on.
  final leaving = before.length > kept, coming = load.plates.length > kept;
  final off = p >= 1 ? 1.0 : Curves.easeInCubic.transform((p / (coming ? 0.45 : 1)).clamp(0, 1));
  final on = p >= 1
      ? 1.0
      : Curves.easeOutCubic.transform(
          ((p - (leaving ? 0.4 : 0)) / (leaving ? 0.6 : 1)).clamp(0, 1),
        );

  final plates = <_Placed>[];
  // More plates than a sleeve holds stand closer.
  double fit(List<DrawnPlate> all) => math.min(
    1,
    (_sleeve - _collar - 4) / all.fold(1.0, (sum, plate) => sum + plate.thickness + 0.2),
  );
  final squeeze = ui.lerpDouble(fit(before), fit(load.plates), p)!;
  var x = 0.0;
  for (final plate in load.plates.take(kept)) {
    plates.add((plate: plate, at: x, shown: 1));
    x += (plate.thickness + 0.2) * squeeze;
  }
  final base = x;
  var end = x;
  void group(Iterable<DrawnPlate> some, double way, double shown) {
    if (shown <= 0) return;
    x = base;
    for (final plate in some) {
      final at = math.min(x + way, _sleeve - 2);
      plates.add((plate: plate, at: at, shown: shown));
      x += (plate.thickness + 0.2) * squeeze;
      end = math.max(end, at + plate.thickness * squeeze);
    }
  }

  if (p < 1 && leaving) group(before.skip(kept), 150 * off, 1 - off);
  if (coming) group(load.plates.skip(kept), 150 * (1 - on), math.min(1, on * 1.6));
  return (plates: plates, end: math.min(end, _sleeve - 20));
}

abstract class _EquipmentPainter extends CustomPainter {
  _EquipmentPainter(this.images) : super(repaint: images);

  final EquipmentImages images;

  Map<String, EquipmentPart> get parts;
  String get view;
  double get px;

  /// Draws a part with x = 0 of the model at [at] on the canvas, [scale] in canvas px per mm.
  void part(Canvas canvas, String name, Offset at, double scale, {double opacity = 1}) {
    final part = parts[name], image = images['${view}_$name'];
    if (part == null || image == null || opacity <= 0) return;
    drawPart(canvas, part, image, px, at, scale, opacity: opacity);
  }

  static void drawPart(
    Canvas canvas,
    EquipmentPart part,
    ui.Image image,
    double px,
    Offset at,
    double scale, {
    double opacity = 1,
  }) {
    final k = scale / px;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      (at - part.at * k) & Size(part.w * k, part.h * k),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity),
    );
  }
}

/// The matrix of a plane square to the axis (a plate's face), for drawing on it in mm: right
/// and down as somebody sees them who stands before the face.
Float64List facePlane(double azimuth, double elevation, Offset at, double scale) {
  final a = azimuth * math.pi / 180, e = elevation * math.pi / 180;
  return Float64List.fromList([
    math.cos(a) * scale, -math.sin(e) * math.sin(a) * scale, 0, 0, //
    0, math.cos(e) * scale, 0, 0, //
    0, 0, 1, 0, //
    at.dx, at.dy, 0, 1,
  ]);
}

/// One sleeve close up, from the end of the bar and a little from the side; the lifter's end
/// runs out of the picture on the left.
class StagePainter extends _EquipmentPainter {
  StagePainter({required EquipmentImages images, required this.load, required this.floorShadow})
    : super(images);

  final SleeveLoad load;
  final Color floorShadow;

  @override
  Map<String, EquipmentPart> get parts => EquipmentParts.stage;
  @override
  String get view => 'stage';
  @override
  double get px => EquipmentParts.stagePx;

  static const _axis = EquipmentParts.stageAxis;
  static const _black = OlympicEquipmentPalette.shade;

  @override
  void paint(Canvas canvas, Size size) {
    if (images['stage_bar'] == null) return;
    final placed = _place(load);
    final (:scale, :flange, :shown) = _frame(size);
    Offset at(double x) => flange + _axis * (x * scale);

    _floor(canvas, placed.plates, at, scale);
    final layer = Offset.zero & size;
    canvas.saveLayer(layer, Paint());
    part(canvas, 'bar', flange, scale);
    for (final (i, it) in placed.plates.indexed) {
      if (i > 0) _shade(canvas, at(it.at), scale, it.plate.diameter / 2, it.plate, it.shown);
      _plate(canvas, it, at(it.at), scale);
    }
    if (placed.plates.isNotEmpty) {
      final paint = placed.plates.last.plate.paint;
      final end = at(placed.end);
      _shade(canvas, end, scale, _collarR, null, 1);
      canvas.save();
      canvas.clipPath(_sleeveFrom(placed.end, at, scale));
      part(canvas, 'bar', flange, scale);
      // The plate mirrored in the chrome, up to the end of the bar.
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          _sleeveFrom(placed.end, at, scale, to: _sleeve),
          _ring(at(_sleeve), scale),
        ),
      );
      part(canvas, 'sleeve_$paint', end, scale);
      canvas.restore();
      part(canvas, 'collar_$paint', end, scale);
    }
    _fade(canvas, size, shown);
    canvas.restore();
  }

  /// How big the picture is and where the flange stands. While plates move, it glides from
  /// what fits the old load to what fits the new one.
  ({double scale, Offset flange, double shown}) _frame(Size size) {
    final before = load.before;
    final (slope, right) = _room(load.plates);
    final (oldSlope, oldRight) = before == null ? (slope, right) : _room(before);
    final p = Curves.easeInOut.transform(load.progress);
    final down = ui.lerpDouble(oldSlope, slope, p)!, wide = ui.lerpDouble(oldRight, right, p)!;
    // A 450 mm plate, the slope of the stack and a little floor fill the height; the plates,
    // the sleeve and a hand's width of shaft the width.
    final scale = math.min(size.height / (452 + down), size.width / (wide + 225 * _face + 40));
    final shown = math.min(size.width, (wide + 780 * _axis.dx) * scale);
    return (
      scale: scale,
      flange: Offset(
        (size.width + shown) / 2 - wide * scale,
        size.height / 2 - (down / 2 + 1) * scale,
      ),
      shown: shown,
    );
  }

  /// How much of its height a round face keeps as width.
  static final _face = math.cos(EquipmentParts.stageAzimuth * math.pi / 180);

  /// What a load needs, in mm on the screen: down from the innermost big plate to the
  /// outermost, and to the right of the flange.
  static (double, double) _room(List<DrawnPlate> plates) {
    var down = 30.0, right = _sleeve * _axis.dx + _sleeveR * _face;
    for (final (:plate, :at, shown: _) in _place(SleeveLoad(plates)).plates) {
      if (plate.diameter >= 400) down = math.max(down, at * _axis.dy);
      right = math.max(right, (at + plate.thickness) * _axis.dx + plate.diameter / 2 * _face);
    }
    return (down, right + 4);
  }

  /// The shaft goes on out of the picture.
  void _fade(Canvas canvas, Size size, double shown) {
    final from = (size.width - shown) / 2;
    final to = from + math.min(shown * 0.24, 90);
    canvas.drawRect(
      // Wider than the layer: at the soft edge of the rectangle a line of the shaft stays.
      (Offset.zero & size).inflate(2),
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(Offset(from, 0), Offset(to, 0), [
          _black.withValues(alpha: 0),
          _black,
        ]),
    );
  }

  void _plate(Canvas canvas, _Placed it, Offset at, double scale) {
    final plate = it.plate;
    if (!plate.blank) {
      part(canvas, plate.part, at, scale, opacity: it.shown);
      return;
    }
    final size = plate.diameter / 228;
    part(canvas, plate.part, at, scale * size, opacity: it.shown);
    final text = TextPainter(
      text: TextSpan(
        text: DrawnPlate.number(plate.weight),
        style: equipmentLetters.copyWith(
          color: OlympicEquipmentPalette.labelLight.withValues(alpha: 0.9 * it.shown),
          fontSize: 44 * size,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.transform(
      facePlane(
        EquipmentParts.stageAzimuth,
        EquipmentParts.stageElevation,
        at + _axis * (16 * size * scale),
        scale,
      ),
    );
    text.paint(canvas, Offset(-text.width / 2, -74 * size - text.height / 2));
    canvas.restore();
    text.dispose();
  }

  /// The soft shade a part throws on what is behind it, never outside of it.
  void _shade(
    Canvas canvas,
    Offset at,
    double scale,
    double radius,
    DrawnPlate? plate,
    double shown,
  ) {
    final depth = plate?.thickness ?? 40;
    final outer = radius + 4 + depth;
    canvas.save();
    canvas.transform(
      facePlane(EquipmentParts.stageAzimuth, EquipmentParts.stageElevation, at, scale),
    );
    canvas.drawCircle(
      Offset(depth * 0.22, depth * 0.34),
      outer,
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = ui.Gradient.radial(
          Offset(depth * 0.22, depth * 0.34),
          outer,
          [
            _black.withValues(alpha: 0.5 * shown),
            _black.withValues(alpha: 0.5 * shown),
            _black.withValues(alpha: 0.16 * shown),
            _black.withValues(alpha: 0),
          ],
          [0, (radius - 2) / outer, (radius + (outer - radius) * 0.45) / outer, 1],
        ),
    );
    canvas.restore();
  }

  /// The floor under the biggest plates.
  void _floor(Canvas canvas, List<_Placed> plates, Offset Function(double) at, double scale) {
    if (plates.isEmpty) return;
    final radius = plates.fold(0.0, (r, it) => math.max(r, it.plate.diameter / 2 * it.shown));
    final big = plates.where((it) => it.plate.diameter / 2 >= radius - 1);
    if (radius < 60 || big.isEmpty) return;
    final width = big.last.at + big.last.plate.thickness;
    const a = EquipmentParts.stageAzimuth * math.pi / 180;
    const e = EquipmentParts.stageElevation * math.pi / 180;
    final under = at(width / 2) + Offset(0, (radius - 1) * math.cos(e) * scale);
    canvas.save();
    // The floor's plane: along the bar, and away from the viewer.
    canvas.transform(
      Float64List.fromList([
        _axis.dx * scale, _axis.dy * scale, 0, 0, //
        math.cos(a) * scale, -math.sin(e) * math.sin(a) * scale, 0, 0, //
        0, 0, 1, 0, //
        under.dx, under.dy, 0, 1,
      ]),
    );
    canvas.scale(width / 2 + 46, radius * 0.62);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1,
          [
            floorShadow,
            floorShadow.withValues(alpha: floorShadow.a * 0.38),
            floorShadow.withValues(alpha: 0),
          ],
          [0, 0.45, 1],
        ),
    );
    canvas.restore();
  }

  Path _ring(Offset at, double scale) =>
      (Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: _sleeveR + 0.4))).transform(
        facePlane(EquipmentParts.stageAzimuth, EquipmentParts.stageElevation, at, scale),
      );

  /// What can be seen of the sleeve outside of [x]: it starts at the round edge toward the
  /// viewer.
  Path _sleeveFrom(double x, Offset Function(double) at, double scale, {double to = _sleeve + 60}) {
    final side = Offset(-_axis.dy, _axis.dx) * ((_sleeveR + 3) * scale / _axis.distance);
    final a = at(x), b = at(to);
    final rod = Path()
      ..moveTo(a.dx + side.dx, a.dy + side.dy)
      ..lineTo(b.dx + side.dx, b.dy + side.dy)
      ..lineTo(b.dx - side.dx, b.dy - side.dy)
      ..lineTo(a.dx - side.dx, a.dy - side.dy)
      ..close();
    return Path.combine(PathOperation.union, rod, _ring(a, scale));
  }

  @override
  bool shouldRepaint(StagePainter old) => old.load != load || old.floorShadow != floorShadow;
}

/// The whole bar from the front, in its true proportions.
class FrontPainter extends _EquipmentPainter {
  FrontPainter({required EquipmentImages images, required this.load, required this.bothSides})
    : super(images);

  final SleeveLoad load;

  /// False: plates on the right end only (a landmine, a loading pin).
  final bool bothSides;

  @override
  Map<String, EquipmentPart> get parts => EquipmentParts.front;
  @override
  String get view => 'front';
  @override
  double get px => EquipmentParts.frontPx;

  @override
  void paint(Canvas canvas, Size size) {
    if (images['front_bar'] == null) return;
    final placed = _place(load);
    final scale = math.min(size.width / 2206, size.height / 456);
    final centre = size.center(Offset.zero);
    const flange = _halfShaft + _flange;
    part(canvas, 'bar', centre + Offset(flange * scale, 0), scale);
    void side() {
      Offset at(double x) => Offset((flange + x) * scale, 0);
      for (final it in placed.plates) {
        final size = it.plate.blank ? it.plate.diameter / 228 : 1.0;
        final name = it.plate.blank ? 'blank_${it.plate.unit}' : it.plate.part;
        part(canvas, name, at(it.at), scale * size, opacity: it.shown);
      }
      if (placed.plates.isNotEmpty) part(canvas, 'collar', at(placed.end), scale);
    }

    canvas.translate(centre.dx, centre.dy);
    side();
    if (bothSides) {
      canvas.scale(-1, 1);
      side();
    }
  }

  @override
  bool shouldRepaint(FrontPainter old) => old.load != load || old.bothSides != bothSides;
}
