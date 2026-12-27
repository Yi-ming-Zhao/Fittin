/// The route of a record: drawn on the device, and on request over a picture of a map. For
/// the picture one point leaves the device, after the lifter agreed, each time anew.
library;

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'cardio_api.dart';
import 'cardio_strings.dart';
import 'route_drawing.dart';

class RoutePanel extends StatefulWidget {
  const RoutePanel({
    super.key,
    required this.id,
    required this.route,
    required this.title,
    required this.withMap,
  });

  final String id;
  final RouteView route;
  final String title;
  final bool withMap;

  @override
  State<RoutePanel> createState() => _RoutePanelState();
}

class _RoutePanelState extends State<RoutePanel> {
  /// The picture that is shown and the lines that belong to it: a new pair replaces both at
  /// once, so the route never lies on another picture.
  (RouteMapView, Uint8List)? _map;
  bool _loading = false;

  Future<void> _open() async {
    final app = context.appRead;
    final w = CardioStrings(app.s);
    if (!app.phone.maps.available) {
      app.say(w.mapSignIn);
      return;
    }
    final sure = await showFittinDialog<bool>(
      context,
      title: w.mapTitle,
      body: w.mapBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(w.mapLoad, true, primary: true),
      ],
    );
    if (sure == true && mounted) await _load(null);
  }

  Future<void> _load(int? zoom) async {
    if (_loading) return;
    setState(() => _loading = true);
    final app = context.appRead;
    final view = await app.attempt(() => app.core.routeMap(widget.id, zoom: zoom));
    final picture = view == null
        ? null
        : await app.phone.maps.load(lat: view.lat, lon: view.lon, zoom: view.zoom);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (view != null && picture != null) _map = (view, picture);
    });
    if (view != null && picture == null) app.say(CardioStrings(app.s).mapFailed);
  }

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final map = _map;
    return FittinCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: map == null ? 4 / 3 : map.$1.width / map.$1.height,
              child: map == null
                  ? RouteDrawing(route: widget.route, semanticsLabel: widget.title)
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(map.$2, fit: BoxFit.fill, gaplessPlayback: true),
                        CustomPaint(painter: _OverMap(map.$1, t)),
                      ],
                    ),
            ),
            if (widget.withMap) ...[
              Container(height: hairline(context), color: t.borderSubtle),
              if (map == null)
                TextAction(
                  key: const Key('show-map'),
                  label: w.showMap,
                  icon: Icons.map_outlined,
                  onPressed: _loading ? null : _open,
                )
              else
                _Controls(
                  map: map.$1,
                  w: w,
                  onZoom: _loading ? null : _load,
                  onClose: () => setState(() => _map = null),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.map,
    required this.w,
    required this.onZoom,
    required this.onClose,
  });

  final RouteMapView map;
  final CardioStrings w;
  final ValueChanged<int?>? onZoom;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final onZoom = this.onZoom;
    Widget button(IconData icon, String label, VoidCallback? onTap) => IconButton(
      constraints: const BoxConstraints(minWidth: Targets.min, minHeight: Targets.min),
      icon: Icon(icon, size: 22),
      tooltip: label,
      onPressed: onTap,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x2),
      child: Row(
        children: [
          button(
            Icons.remove_rounded,
            w.zoomOut,
            onZoom == null || map.zoom <= map.leastZoom ? null : () => onZoom(map.zoom - 1),
          ),
          button(
            Icons.add_rounded,
            w.zoomIn,
            onZoom == null || map.zoom >= map.mostZoom ? null : () => onZoom(map.zoom + 1),
          ),
          button(Icons.fit_screen_rounded, w.mapFit, onZoom == null ? null : () => onZoom(null)),
          Expanded(
            child: Text(
              w.mapCredit,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.eyebrow.copyWith(letterSpacing: 0),
            ),
          ),
          button(Icons.close_rounded, w.mapClose, onClose),
        ],
      ),
    );
  }
}

/// The route on the picture, in the picture's own pixels.
class _OverMap extends CustomPainter {
  const _OverMap(this.map, this.theme);

  final RouteMapView map;
  final FittinTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / map.width;
    Offset at(RoutePlace place) => Offset(place.x * scale, place.y * scale);
    canvas.clipRect(Offset.zero & size);
    for (final line in map.lines) {
      if (line.isEmpty) continue;
      final path = Path()..moveTo(at(line.first).dx, at(line.first).dy);
      for (final place in line.skip(1)) {
        path.lineTo(at(place).dx, at(place).dy);
      }
      Paint stroke(double width, Color color) => Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      // The picture is light in every palette, so the line has a dark edge.
      canvas
        ..drawPath(path, stroke(6, const Color(0xCC1A1712)))
        ..drawPath(path, stroke(3.5, theme.accent));
    }
    for (final (place, filled) in [(map.start, false), (map.finish, true)]) {
      canvas
        ..drawCircle(at(place), 7, Paint()..color = const Color(0xFF1A1712))
        ..drawCircle(
          at(place),
          filled ? 5 : 3,
          Paint()..color = filled ? theme.accent : const Color(0xFFFFFFFF),
        );
    }
  }

  @override
  bool shouldRepaint(_OverMap old) => old.map != map || old.theme != theme;
}
