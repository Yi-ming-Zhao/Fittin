/// A dumbbell, or a pair when the weight is per hand: rendered like the plates (tool/models),
/// in the sizes a rack has, with its weight engraved on the steel plate of the head and
/// "Per dumbbell" under it.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../palettes.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import 'equipment_images.dart';
import 'equipment_painter.dart';
import 'equipment_parts.dart';

class DumbbellGlyph extends StatefulWidget {
  const DumbbellGlyph({
    super.key,
    required this.weight,
    required this.unit,
    this.perHand = true,
    this.large = false,
    this.stage = false,
    this.caption = true,
    this._height,
  });

  /// Already formatted: "22.5".
  final String weight;
  final String unit;
  final bool perHand;

  /// A third bigger, where there is room (a warm-up card).
  final bool large;

  /// The big drawing of the session card.
  final bool stage;
  final bool caption;
  final double? _height;

  double get height => _height ?? (stage ? 150 : (large ? 90 : 64));

  @override
  State<DumbbellGlyph> createState() => _DumbbellGlyphState();
}

class _DumbbellGlyphState extends State<DumbbellGlyph> {
  @override
  void initState() {
    super.initState();
    unawaited(
      EquipmentImages.instance.load([
        for (var i = 0; i < EquipmentParts.bells.length; i++) 'bell_$i',
      ]),
    );
  }

  /// The size of a rack that weighs this much, or the nearest lighter one.
  int get _size {
    final value = double.tryParse(widget.weight.replaceAll(',', '')) ?? 0;
    final kg = widget.unit == 'lb' ? value * 0.45359237 : value;
    return math.max(0, EquipmentParts.bells.lastIndexWhere((bell) => kg >= bell.kg));
  }

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final what = s.t(widget.perHand ? 'perDumbbell' : 'combinedLoad');
    return Semantics(
      image: true,
      label: '${widget.weight} ${widget.unit}, $what',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: widget.height,
            width: DumbbellPainter.width(widget.height, pair: widget.perHand),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: DumbbellPainter(
                  images: EquipmentImages.instance,
                  size: _size,
                  label: widget.weight,
                  pair: widget.perHand,
                  floorShadow: t.shadowStrong,
                  labelStyle: type.numberAt(11, weight: FontWeight.w700),
                ),
              ),
            ),
          ),
          if (widget.caption) ...[
            const SizedBox(height: Space.x2),
            Text(
              what,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: type.label.copyWith(color: t.fgMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class DumbbellPainter extends CustomPainter {
  DumbbellPainter({
    required this.images,
    required this.size,
    required this.label,
    required this.pair,
    required this.floorShadow,
    required this.labelStyle,
  }) : super(repaint: images);

  final EquipmentImages images;

  /// Index in [EquipmentParts.bells].
  final int size;
  final String label;
  final bool pair;
  final Color floorShadow;
  final TextStyle labelStyle;

  static const _a = EquipmentParts.bellAzimuth * math.pi / 180;
  static const _e = EquipmentParts.bellElevation * math.pi / 180;

  /// On the screen, per mm: along the handle, and away from the viewer on the floor.
  static final _along = Offset(math.sin(_a), math.cos(_a) * math.sin(_e));
  static final _away = Offset(math.cos(_a), -math.sin(_a) * math.sin(_e));

  /// The room a pair or a single one takes at this height, in mm of the real thing.
  static Size _extent(BellMeasure bell, {required bool pair}) {
    final step = pair ? _step(bell) : Offset.zero;
    return Size(
      bell.length * _along.dx + bell.diameter * _away.dx + step.dx,
      bell.length * _along.dy + bell.diameter * 1.0 - step.dy,
    );
  }

  static Offset _step(BellMeasure bell) => _away * (bell.diameter * 1.22);

  static double width(double height, {required bool pair}) => height * (pair ? 2.1 : 1.75);

  @override
  void paint(Canvas canvas, Size area) {
    final bell = EquipmentParts.bells[size];
    final image = images['bell_$size'];
    if (image == null) return;
    // Bigger weights are bigger, but the smallest one can still be read: half of the way
    // from 1 to 100 kg is drawn.
    final last = EquipmentParts.bells.length - 1;
    final fill = 0.66 + 0.34 * size / last;
    final extent = _extent(bell, pair: pair);
    final scale = fill * math.min(area.width / extent.width, (area.height - 4) / extent.height);
    final step = pair ? _step(bell) * scale : Offset.zero;
    final near = area.center(Offset.zero) - step / 2 - const Offset(0, 1);
    for (final at in [if (pair) near + step, near]) {
      _floor(canvas, bell, at, scale);
      final k = scale / bell.px;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        (at - bell.part.at * k) & Size(bell.part.w * k, bell.part.h * k),
        Paint()..filterQuality = FilterQuality.medium,
      );
      _engrave(canvas, bell, at, scale);
    }
  }

  void _floor(Canvas canvas, BellMeasure bell, Offset at, double scale) {
    final under = at + Offset(0, bell.diameter / 2 * math.cos(_e) * scale);
    canvas.save();
    canvas.translate(under.dx, under.dy);
    canvas.transform(
      Matrix4(
        _along.dx,
        _along.dy,
        0,
        0, //
        _away.dx,
        _away.dy,
        0,
        0, //
        0,
        0,
        1,
        0, //
        0,
        0,
        0,
        1,
      ).storage,
    );
    canvas.scale(bell.length * 0.56 * scale, bell.diameter * 0.5 * scale);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            floorShadow,
            floorShadow.withValues(alpha: floorShadow.a * 0.6),
            floorShadow.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
    );
    canvas.restore();
  }

  /// The weight on the steel plate of the near head: dark, with a light lower edge.
  void _engrave(Canvas canvas, BellMeasure bell, Offset at, double scale) {
    final radius = bell.diameter * 0.285;
    canvas.save();
    canvas.transform(
      facePlane(
        EquipmentParts.bellAzimuth,
        EquipmentParts.bellElevation,
        at + _along * ((bell.length / 2 - 0.3) * scale),
        scale,
      ),
    );
    void text(Offset by, Color color) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: labelStyle.copyWith(color: color, fontSize: 100, height: 1, letterSpacing: -2),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final fit = math.min(radius * 1.5 / painter.width, radius * 1.15 / 100);
      canvas.save();
      canvas.translate(by.dx, by.dy);
      canvas.scale(fit);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
      painter.dispose();
    }

    text(const Offset(0, 1.4), OlympicEquipmentPalette.labelLight.withValues(alpha: 0.45));
    text(Offset.zero, OlympicEquipmentPalette.labelDark.withValues(alpha: 0.92));
    canvas.restore();
  }

  @override
  bool shouldRepaint(DumbbellPainter old) =>
      old.size != size ||
      old.label != label ||
      old.pair != pair ||
      old.floorShadow != floorShadow ||
      old.labelStyle != labelStyle;
}
