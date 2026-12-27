/// A route as a drawing: north up, no map and no network. The gaps in it stay open.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../bridge/core.dart';
import '../../design/design.dart';

class RouteDrawing extends StatelessWidget {
  const RouteDrawing({super.key, required this.route, this.live = false, this.semanticsLabel});

  final RouteView route;

  /// It goes on: its end is where the lifter is now.
  final bool live;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Semantics(
      label: semanticsLabel,
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _RoutePainter(
            route: route,
            theme: context.tokens,
            live: live,
            mark: type.eyebrow.copyWith(letterSpacing: 0, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.route, required this.theme, required this.live, required this.mark});

  final RouteView route;
  final FittinTheme theme;
  final bool live;
  final TextStyle mark;

  static const _margin = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    _paper(canvas, size);
    final room = Size(
      math.max(size.width - 2 * _margin, 1),
      math.max(size.height - 2 * _margin, 1),
    );
    // As large as it fits, the same scale both ways.
    final scale = math.min(
      route.width > 0 ? room.width / route.width : double.infinity,
      route.height > 0 ? room.height / route.height : double.infinity,
    );
    final by = scale.isFinite ? scale : 1.0;
    final left = (size.width - route.width * by) / 2, top = (size.height - route.height * by) / 2;
    Offset at(RoutePlace place) => Offset(left + place.x * by, top + place.y * by);

    for (final line in route.lines) {
      if (line.isEmpty) continue;
      final path = Path()..moveTo(at(line.first).dx, at(line.first).dy);
      for (final place in line.skip(1)) {
        final to = at(place);
        path.lineTo(to.dx, to.dy);
      }
      Paint stroke(double width, Color color) => Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas
        ..drawPath(path, stroke(10, theme.accent.withValues(alpha: 0.1)))
        ..drawPath(path, stroke(3, theme.accent));
    }
    _marks(canvas, size, at);
    _spot(canvas, at(route.start), filled: false);
    _spot(canvas, at(route.finish), filled: true);
  }

  /// A quiet grid, like the paper of a map.
  void _paper(Canvas canvas, Size size) {
    final line = Paint()
      ..color = theme.borderSubtle.withValues(alpha: 0.45)
      ..strokeWidth = 0.5;
    const step = 32.0;
    for (var x = size.width % step / 2; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = size.height % step / 2; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  /// Kilometres as small numbers; one that would lie on another or on an end is left out.
  void _marks(Canvas canvas, Size size, Offset Function(RoutePlace) at) {
    final taken = [at(route.start), at(route.finish)];
    for (final kilometre in route.kilometres) {
      final place = at(kilometre.place);
      if (taken.any((other) => (other - place).distance < 24)) continue;
      taken.add(place);
      final text = TextPainter(
        text: TextSpan(
          text: '${kilometre.km}',
          style: mark.copyWith(color: theme.fgDim, fontSize: 10, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final radius = math.max(text.width, text.height) / 2 + 4;
      canvas
        ..drawCircle(place, radius, Paint()..color = theme.surfaceSolid)
        ..drawCircle(
          place,
          radius,
          Paint()
            ..color = theme.borderHi
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.75,
        );
      text.paint(canvas, place - Offset(text.width / 2, text.height / 2));
    }
  }

  void _spot(Canvas canvas, Offset at, {required bool filled}) {
    final color = filled && live ? theme.success : theme.accent;
    if (filled && live) {
      canvas.drawCircle(at, 13, Paint()..color = color.withValues(alpha: 0.18));
    }
    canvas
      ..drawCircle(at, 7.5, Paint()..color = theme.bg)
      ..drawCircle(at, 5.5, Paint()..color = color);
    if (!filled) canvas.drawCircle(at, 2.6, Paint()..color = theme.bg);
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.route != route || old.theme != theme || old.live != live;
}
