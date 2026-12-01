import 'dart:ui' as ui;
import 'dart:math' as m;
import 'package:flutter/material.dart';
import '../../domain/equipment_geometry.dart';
import '../../domain/weight_tools.dart';

/// Orthographic rendering of turned parts in millimetres. The same scene
/// drives the set card, the calculator and the magnified sleeve inspector.
class StrengthHardware extends StatelessWidget {
  const StrengthHardware({
    super.key,
    this.load,
    this.dumbbellKg,
    this.faceLabel = '',
    required this.zh,
    required this.height,
    required this.description,
  });
  final PlateBreakdownResult? load;
  final double? dumbbellKg;
  final String faceLabel, description;
  final bool zh;
  final double height;
  @override
  Widget build(BuildContext context) {
    final assembly = load == null ? null : BarAssembly(load!);
    Widget draw(double yaw, bool close, {bool macro = false}) =>
        RepaintBoundary(
          child: CustomPaint(
            painter: HardwarePainter(
              assembly: assembly,
              dumbbellKg: dumbbellKg,
              label: faceLabel,
              yaw: yaw,
              close: close,
              macro: macro,
            ),
            isComplex: true,
            size: Size.infinite,
          ),
        );
    Future<void> inspect() async {
      double angle = 0.78;
      int mode = assembly != null ? 1 : 0;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          assembly == null
                              ? (zh ? '哑铃细节' : 'Dumbbell detail')
                              : (zh ? '杠铃装配' : 'Bar assembly'),
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      CloseButton(onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  if (assembly != null)
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: 0,
                          label: Text(zh ? '整杆' : 'Whole bar'),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text(zh ? '装片端' : 'Sleeve'),
                        ),
                        ButtonSegment(
                          value: 2,
                          label: Text(zh ? '卡扣' : 'Collar'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (v) => update(() => mode = v.single),
                    ),
                  SizedBox(
                    height: 225,
                    width: double.infinity,
                    child: draw(angle, mode != 0, macro: mode == 2),
                  ),
                  Slider(
                    value: angle,
                    min: 0.13,
                    max: 1.2,
                    semanticFormatterCallback: (v) =>
                        '${(v * 180 / m.pi).round()}°',
                    onChanged: (v) => update(() => angle = v),
                  ),
                  Text(description),
                  if (assembly != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      zh
                          ? '杆 ${_fmt(load!.barWeight)} ${load!.unit}  ·  ${assembly.weighted ? "计重卡扣" : "不计重弹簧夹"} × 2'
                          : 'Bar ${_fmt(load!.barWeight)} ${load!.unit} · ${assembly.weighted ? "weighted collars" : "uncounted spring clips"} × 2',
                    ),
                    if (assembly.weighted)
                      Text(
                        '${zh ? "每只卡扣" : "Each collar"}: ${_fmt(load!.collarEach)} ${load!.unit}',
                      ),
                    Text(
                      '${zh ? "按器材合计" : "Assembled load"}: ${_fmt(load!.mountedWeight)} ${load!.unit}',
                    ),
                    if (assembly.overflow)
                      Text(
                        zh
                            ? '这组片超出参考套筒的可装长度，请减少片数或核对实际器材。'
                            : 'Stack exceeds the reference sleeve. Check actual sleeve length.',
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      label: '$description · ${zh ? "查看器材细节" : "Inspect equipment"}',
      child: InkWell(
        onTap: inspect,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: draw(assembly == null ? 0.62 : 0.82, false),
        ),
      ),
    );
  }
}

String _fmt(double v) => v == v.roundToDouble()
    ? v.toStringAsFixed(0)
    : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

class HardwarePainter extends CustomPainter {
  HardwarePainter({
    required this.assembly,
    required this.dumbbellKg,
    required this.label,
    required this.yaw,
    required this.close,
    this.macro = false,
  });
  final BarAssembly? assembly;
  final double? dumbbellKg;
  final String label;
  final double yaw;
  final bool close, macro;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.width.isFinite || !size.height.isFinite) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scene = _MetalScene(
      canvas,
      size,
      yaw,
      close,
      macro,
      assembly,
      dumbbellKg,
      label,
    );
    scene.render();
    canvas.restore();
  }

  bool _sameLoad(PlateBreakdownResult? a, PlateBreakdownResult? b) {
    if (identical(a, b)) return true;
    if (a == null ||
        b == null ||
        a.unit != b.unit ||
        a.barWeight != b.barWeight ||
        a.collarEach != b.collarEach ||
        a.platesPerSide.length != b.platesPerSide.length) {
      return false;
    }
    for (var i = 0; i < a.platesPerSide.length; i++) {
      if (a.platesPerSide[i].weight != b.platesPerSide[i].weight ||
          a.platesPerSide[i].count != b.platesPerSide[i].count) {
        return false;
      }
    }
    return true;
  }

  @override
  bool shouldRepaint(HardwarePainter old) =>
      !_sameLoad(assembly?.load, old.assembly?.load) ||
      dumbbellKg != old.dumbbellKg ||
      label != old.label ||
      yaw != old.yaw ||
      close != old.close ||
      macro != old.macro;
}

class _MetalScene {
  _MetalScene(
    this.c,
    this.size,
    this.yaw,
    this.close,
    this.macro,
    this.bar,
    this.kg,
    this.label,
  );
  final Canvas c;
  final Size size;
  final double yaw;
  final bool close, macro;
  final BarAssembly? bar;
  final double? kg;
  final String label;
  late final double a = m.cos(yaw), b = m.sin(yaw);
  static const pitch = 0.18;
  late final double cp = m.cos(pitch), sp = m.sin(pitch);
  double scale = 1, focus = 0;
  Offset p(double x, double y, double z) => Offset(
    size.width / 2 + scale * ((x - focus) * a - z * b),
    size.height / 2 + scale * (-y * cp + ((x - focus) * b + z * a) * sp),
  );
  Offset rim(double x, double r, double angle) =>
      p(x, r * m.cos(angle), r * m.sin(angle));
  static const steel = Color(0xffa4a6a9),
      chrome = Color(0xffc6c9cb),
      edge = Color(0xff51565a),
      rubber = Color(0xff323337);
  final paint = Paint()..isAntiAlias = true;
  Color light(Color base, double n, {double spec = 0}) {
    int ch(double x) => (x * 255 * n + 255 * spec).round().clamp(0, 255);
    return Color.fromARGB(255, ch(base.r), ch(base.g), ch(base.b));
  }

  void line(Offset x, Offset y, Color color, double width) {
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;
    c.drawLine(x, y, paint);
  }

  Path polygon(List<Offset> ps) {
    final path = Path()..moveTo(ps.first.dx, ps.first.dy);
    for (final v in ps.skip(1)) {
      path.lineTo(v.dx, v.dy);
    }
    return path..close();
  }

  void fill(Path path, Color color) {
    paint
      ..shader = null
      ..style = PaintingStyle.fill
      ..color = color;
    c.drawPath(path, paint);
  }

  void ring(double x, double r, Color col, double width, {int sides = 68}) {
    final path = polygon([
      for (var i = 0; i < sides; i++) rim(x, r, i * 2 * m.pi / sides),
    ]);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = col;
    c.drawPath(path, paint);
  }

  void turned(
    double low,
    double high,
    double r0,
    double r1,
    Color base, {
    bool metallic = true,
    int sides = 56,
    bool cap = true,
  }) {
    if (metallic && r0 == r1 && sides >= 40) {
      final tangent = m.atan2(-sp, a * cp), mid = p((low + high) * .5, 0, 0);
      final axis = p(high, 0, 0) - p(low, 0, 0);
      final normal = Offset(-axis.dy, axis.dx) / axis.distance;
      final radius = (rim(low, r0, tangent) - p(low, 0, 0)).distance;
      final shell = polygon([
        for (var i = 0; i <= 42; i++) rim(low, r0, tangent + i * m.pi / 42),
        for (var i = 42; i >= 0; i--) rim(high, r0, tangent + i * m.pi / 42),
      ]);
      paint
        ..style = PaintingStyle.fill
        ..color = Colors.white
        ..shader = ui.Gradient.linear(
          mid - normal * radius,
          mid + normal * radius,
          [
            light(base, .54),
            light(base, 1.27),
            light(base, 1.45),
            light(base, .92),
            light(base, .57),
            light(base, .83),
            light(base, .36),
          ],
          [0, .14, .26, .42, .64, .79, 1],
        );
      c.drawPath(shell, paint);
      paint.shader = null;
    } else {
      final fs = <({double depth, int i})>[
        for (var i = 0; i < sides; i++)
          (depth: m.sin((i + 0.5) * 2 * m.pi / sides), i: i),
      ]..sort((a, b) => a.depth.compareTo(b.depth));
      final slope = (r0 - r1) / m.max(0.001, high - low),
          norm = m.sqrt(1 + slope * slope);
      for (final f in fs) {
        final t = f.i * 2 * m.pi / sides,
            u = (f.i + 1) * 2 * m.pi / sides,
            mid = (t + u) / 2,
            ny = m.cos(mid),
            nz = m.sin(mid);
        final diffuse = ((ny * 0.81 + nz * 0.43 + slope * 0.40) / norm).clamp(
          0.0,
          1.0,
        );
        final shiny = metallic
            ? 0.55 *
                  m.pow(m.max(0, (ny * 0.57 + nz * 0.82) / norm), 13).toDouble()
            : 0.075 * m.pow(diffuse, 4).toDouble();
        final color = light(base, 0.43 + 0.66 * diffuse, spec: shiny);
        final path = polygon([
          rim(low, r0, t),
          rim(high, r1, t),
          rim(high, r1, u),
          rim(low, r0, u),
        ]);
        fill(path, color);
        // Slight overdraw suppresses seams between adjacent tessellated faces.
        line(rim(low, r0, t), rim(high, r1, t), color, 0.4);
      }
    }
    if (cap) {
      final path = polygon([
        for (var i = 0; i < sides; i++) rim(high, r1, i * 2 * m.pi / sides),
      ]);
      final bounds = path.getBounds();
      paint
        ..style = PaintingStyle.fill
        ..color = Colors.white
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light(base, 1.25), light(base, 0.88), light(base, 0.61)],
        ).createShader(bounds);
      c.drawPath(path, paint);
      paint.shader = null;
    }
  }

  void knurl(double l, double h, double r) {
    final step = m.max(2.1, 1.7 / scale);
    for (var x = l; x < h - step; x += step) {
      line(
        rim(x, r, 0.35),
        rim(x + step, r, 2.65),
        const Color(0x80616669),
        0.65,
      );
      line(
        rim(x + step, r, 0.35),
        rim(x, r, 2.65),
        const Color(0x70e5e4df),
        0.6,
      );
    }
  }

  void shaft() {
    turned(-659, 659, 14.5, 14.5, steel);
    for (final pair in [(-638.0, -216.0), (-62.0, 62.0), (216.0, 638.0)]) {
      knurl(pair.$1, pair.$2, 14.6);
    }
    for (final x in [-405.0, 405.0]) {
      turned(x - 2, x + 2, 14.55, 14.55, chrome);
      ring(x + 2, 14.6, edge, 0.55);
    }
  }

  void sleeve(int side) {
    final lo = side < 0 ? -1100.0 : BarAssembly.shoulder,
        hi = side < 0 ? -BarAssembly.shoulder : 1100.0;
    turned(lo, hi, 25, 25, steel);
    final step = m.max(2.8, 2.2 / scale);
    for (var x = lo + 3; x < hi; x += step) {
      ring(x, 24.9, const Color(0x70929597), 0.5);
    }
    if (side > 0) {
      turned(1096, 1100, 25, 23, chrome);
      ring(1100, 20, edge, 0.8);
      ring(1100, 15, chrome, 0.7);
    }
  }

  void shoulder(int side) {
    final x = side * BarAssembly.shoulder;
    final l = side > 0 ? x - 20 : x, h = l + 20;
    turned(l, l + 3, 34, 38, steel);
    turned(l + 3, h - 3, 38, 38, chrome);
    turned(h - 3, h, 38, 34, steel);
  }

  void faceText(
    double x,
    double y,
    double r,
    String txt, {
    Color col = const Color(0xffede9df),
    double ratio = .22,
  }) {
    final center = p(x, y, 0);
    final painter = TextPainter(
      text: TextSpan(
        text: txt,
        style: TextStyle(
          color: col,
          fontWeight: FontWeight.w800,
          fontSize: m.max(4, r * scale * ratio),
          fontFamily: 'Inter',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(-0.14);
    c.scale(b.clamp(0.32, 1.0), 1);
    painter.paint(c, Offset(-painter.width / 2, -painter.height / 2));
    c.restore();
  }

  void disc(MountedDisc d) {
    final l = m.min(d.inner, d.outer),
        h = m.max(d.inner, d.outer),
        r = d.shape.diameter / 2,
        bevel = m.min(3.2, (h - l) * 0.21),
        color = Color(d.shape.color);
    turned(l, l + bevel, r - 4, r, color, metallic: false);
    turned(l + bevel, h - bevel, r, r, color, metallic: false);
    turned(h - bevel, h, r, r - 4, color, metallic: false);
    ring(h, r - 6, light(color, 1.34), m.max(0.6, scale * 2.4));
    ring(h, r * .86, light(color, .66), m.max(.55, scale * 1.8));
    ring(h, r * .83, light(color, 1.16), m.max(.55, scale * 1.5));
    texture(h, r, rubberSkin: false);
    if (r * scale > 15) {
      faceText(
        h,
        r * .57,
        r,
        _fmt(d.weight),
        col: d.weight == 5 ? edge : const Color(0xffefece5),
      );
      faceText(
        h,
        -r * .64,
        r,
        bar!.load.unit == 'lbs' ? 'LB' : 'KG',
        ratio: .125,
      );
    }
    turned(h, h + 0.7, 32, 32, edge);
    ring(h + 1, 26, chrome, 0.6);
  }

  void clasp(int side) {
    final s = bar!, x = s.collarStart * side;
    if (!s.weighted) {
      final coil = Path();
      for (var i = 0; i <= 175; i++) {
        final t = i / 175,
            theta = t * 4.6 * m.pi + .45,
            pt = rim(x + side * (3 + t * 19), 28.4, theta);
        if (i == 0) {
          coil.moveTo(pt.dx, pt.dy);
        } else {
          coil.lineTo(pt.dx, pt.dy);
        }
      }
      for (final layer in [
        (7.0, edge),
        (4.0, chrome),
        (1.3, const Color(0xfff1f0ec)),
      ]) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = m.max(.55, layer.$1 * scale)
          ..color = layer.$2;
        c.drawPath(coil, paint);
      }
      for (final dir in [-1, 1]) {
        final start = p(x + side * (dir < 0 ? 3 : 22), 18, dir * 22.0),
            bend = p(x + side * 14, 55, dir * 46.0),
            end = p(x + side * 22, 83, dir * 40.0);
        line(start, bend, chrome, m.max(1.05, 4 * scale));
        line(bend, end, edge, m.max(1.6, 8 * scale));
      }
      return;
    }
    final l = side > 0 ? x : x - 60, h = l + 60;
    turned(l, l + 6, 53, 59, chrome);
    turned(l + 6, l + 17, 59, 59, steel);
    turned(l + 17, h - 7, 55, 55, chrome);
    turned(h - 7, h, 55, 49, steel);
    for (var i = 2; i < 12; i += 3) {
      ring(l + 5 + i, 59, edge, .6);
    }
    ring(h, 40, edge, .9);
    ring(h, 31, chrome, .7);
    if (scale > .45) {
      faceText(
        h,
        -39,
        50,
        '${_fmt(s.load.collarEach)} ${s.load.unit}',
        ratio: .21,
      );
      for (var i = 0; i < 9; i++) {
        final t = (i + 1) * .3;
        line(
          rim(l + 6, 59, t),
          rim(l + 16, 59, t + .12),
          light(edge, 1.45),
          .7,
        );
      }
    }
    final pivot = p(l + 34, 44, 11),
        elbow = p(l + 34, 69, 20),
        end = p(l + 51, 69, 61);
    paint
      ..style = PaintingStyle.fill
      ..color = edge;
    c.drawCircle(pivot, m.max(1.0, 8 * scale), paint);
    paint.color = chrome;
    c.drawCircle(pivot, m.max(.7, 4 * scale), paint);
    line(pivot, elbow, edge, m.max(1.4, 12 * scale));
    line(elbow, end, chrome, m.max(1.3, 10 * scale));
    line(end, p(l + 55, 69, 66), edge, m.max(1.7, 15 * scale));
  }

  void texture(double x, double r, {required bool rubberSkin}) {
    if (r * scale < 19) return;
    final count = (r * scale * 2.1).round().clamp(36, 450);
    for (var i = 1; i <= count; i++) {
      final t = i * 2.3999632, radius = r * m.sqrt(i / (count + 1)) * .92;
      final at = p(x, radius * m.cos(t), radius * m.sin(t));
      paint
        ..style = PaintingStyle.fill
        ..color = (i % 4 == 0 ? Colors.white : Colors.black).withValues(
          alpha: rubberSkin ? 0.14 : .09,
        );
      c.drawCircle(at, rubberSkin ? 0.48 : .37, paint);
    }
  }

  void head(double l, double h, double r) {
    turned(l, l + 8, r * .83, r, rubber, metallic: false, sides: 12);
    turned(l + 8, h - 9, r, r, rubber, metallic: false, sides: 12);
    turned(h - 9, h, r, r * .83, rubber, metallic: false, sides: 12);
    ring(h, r * .76, const Color(0xff55565b), 1, sides: 12);
    texture(h, r * .82, rubberSkin: true);
    if (l < 0) {
      turned(h, h + 2, r * .35, r * .32, edge);
      ring(h + 2, r * .29, chrome, .8);
      return;
    }
    ring(h, r * .50, light(rubber, 1.4), .8);
    if (label.isNotEmpty) {
      faceText(h, r * .05, r, label.split(' ').first, ratio: .48);
      faceText(h, -r * .32, r, unitLabel, ratio: .12);
    }
  }

  String get unitLabel =>
      label.endsWith('lb') ? 'LB' : (label.endsWith('kg') ? 'KG' : '');
  void render() {
    final s = bar;
    if (s != null) {
      focus = close ? m.min(900, s.collarStart + 5) : 0;
      scale =
          m.min(
            size.width / (close ? 720 : 2200 * a + 125),
            size.height / (close ? 520 : 510 + 2200 * b * sp),
          ) *
          .98;
      if (macro) {
        focus = s.collarStart + s.collarWidth * 0.55;
        scale = m.min(size.width / 290, size.height / 200);
      }
      sleeve(-1);
      clasp(-1);
      for (final d in s.discs.where((d) => d.side < 0).toList().reversed) {
        disc(d);
      }
      shoulder(-1);
      shaft();
      shoulder(1);
      sleeve(1);
      for (final d in s.discs.where((d) => d.side > 0)) {
        disc(d);
      }
      clasp(1);
      // Forward exposed sleeve interrupts the disc face through its central bore.
      final start = s.collarStart + s.collarWidth;
      if (start < 1095) {
        turned(start, 1097, 25, 25, steel);
        final step = m.max(3.5, 2.1 / scale);
        for (var v = start; v < 1097; v += step) {
          ring(v, 25, const Color(0x80909396), 0.55);
        }
        turned(1097, 1100, 25, 23, chrome);
        ring(1100, 19, edge, .8);
        ring(1100, 15, chrome, .65);
        turned(1100, 1100.6, 12, 12, edge);
        if (scale > .38) {
          faceText(1101, 0, 18, _fmt(s.load.barWeight), ratio: .65);
        }
      }
    } else {
      final w = (kg ?? 12).clamp(1, 100),
          r = (49 + m.sqrt(w) * 8.6).clamp(52, 122).toDouble(),
          depth = 33 + w * .85;
      scale =
          m.min(
            size.width / (165 + 2 * depth + 2 * r * b),
            size.height / (2 * r + 42),
          ) *
          .94;
      head(-65 - depth, -65, r);
      turned(-65, 65, 19, 19, chrome);
      knurl(-55, 55, 19.2);
      for (final x in [-64.0, 60.0]) {
        turned(x, x + 4, 23, 23, edge);
      }
      head(65, 65 + depth, r);
    }
  }
}
