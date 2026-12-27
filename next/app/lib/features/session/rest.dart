/// The rest between sets as it is shown: counted up from the set done last, in one colour
/// until the planned rest is over and in another after it. In the card's head, as the ring
/// around the card, and as a pill above the tab bar when the session is left. The rest
/// itself (its start, the sound at its end) is [AppState]'s.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../design/design.dart';
import '../../widgets/seconds.dart';
import '../../widgets/set_strings.dart';

/// Where a rest is: nothing is planned, before the planned end, or after it.
enum RestPhase { open, within, over }

RestPhase restPhase(RestTimer rest, double now) => rest.planned == null
    ? RestPhase.open
    : rest.overAt(now)
    ? RestPhase.over
    : RestPhase.within;

Color restColor(FittinTheme t, RestPhase phase) => switch (phase) {
  RestPhase.open => t.fgDim,
  RestPhase.within => t.restWithin,
  RestPhase.over => t.restOver,
};

/// The colour of the time: while the rest stands still it is quiet.
Color restInk(FittinTheme t, RestTimer rest, double now) =>
    rest.paused ? t.fgMuted : restColor(t, restPhase(rest, now));

/// "of 3:00" while it is planned, "+0:25" after that, "paused" while it stands still. Not
/// only the colour says it.
String? restNote(Strings s, RestTimer rest, double now) => rest.paused
    ? s.ss('restPaused')
    : switch (restPhase(rest, now)) {
        RestPhase.open => null,
        RestPhase.within => s.ss('restOf', {'time': clock(rest.planned!)}),
        RestPhase.over => '+${clock(rest.secondsAt(now) - rest.planned!)}',
      };

/// The rest of [workout], if there is one, and where it is. Builds again when another set
/// is done and at the moment the planned rest is over, not every second.
class RestWatch extends StatefulWidget {
  const RestWatch({super.key, required this.workout, required this.builder});

  final String workout;
  final Widget Function(BuildContext context, RestTimer? rest, RestPhase phase) builder;

  @override
  State<RestWatch> createState() => _RestWatchState();
}

class _RestWatchState extends State<RestWatch> {
  double? _watched;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final rest = app.rest?.workout == widget.workout ? app.rest : null;
    final end = rest?.end;
    if (end != _watched) {
      _timer?.cancel();
      _watched = end;
      final left = end == null ? 0.0 : end - app.nowMs();
      if (left > 0) {
        _timer = Timer(Duration(milliseconds: left.ceil()), () => setState(() {}));
      }
    }
    return widget.builder(
      context,
      rest,
      rest == null ? RestPhase.open : restPhase(rest, app.nowMs()),
    );
  }
}

/// The line around the card: it grows from the middle of the top edge down both sides and
/// closes at the bottom when the planned rest is over, a little wider then: it is seen from
/// the bar.
class RestRing extends StatelessWidget {
  const RestRing({super.key, required this.rest});

  final RestTimer rest;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final app = context.appRead;
    final planned = rest.planned;
    if (planned == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: EverySecond(
        builder: (context) {
          final now = app.nowMs();
          final phase = restPhase(rest, now);
          return CustomPaint(
            painter: _RingPainter(
              share: (rest.secondsAt(now) / planned).clamp(0.0, 1.0),
              color: restColor(t, phase),
              width: phase == RestPhase.over ? 3 : 2,
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.share, required this.color, required this.width});

  final double share, width;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - width, h = size.height - width;
    if (w <= 0 || h <= 0 || share <= 0) return;
    final r = math.min(Radii.setCard - width / 2, math.min(w, h) / 2);
    // Half the outline, from the middle of the top edge clockwise to the middle of the
    // bottom; the other half is its mirror image.
    final half = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: Radius.circular(r))
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))
      ..lineTo(w / 2, h);
    final metric = half.computeMetrics().first;
    final part = metric.extractPath(0, metric.length * share);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.save();
    canvas.translate(width / 2, width / 2);
    canvas.drawPath(part, line);
    canvas.translate(w, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(part, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share || old.color != color || old.width != width;
}

/// "Rest 1:32 of 3:00", then "Rest 3:25 +0:25", on one line. The time is the largest thing
/// of the card's head: it is read from the bar.
class RestClock extends StatelessWidget {
  const RestClock({super.key, required this.rest, this.size = NumSize.stat});

  final RestTimer rest;
  final NumSize size;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final app = context.appRead;
    return EverySecond(
      builder: (context) {
        final now = app.nowMs();
        final phase = restPhase(rest, now);
        final color = restInk(t, rest, now);
        final note = restNote(s, rest, now);
        final over = phase == RestPhase.over;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(s.ss('restLabel'), style: type.label.copyWith(color: t.fgDim)),
            const SizedBox(width: Space.x2),
            BigNum(clock(rest.secondsAt(now)), size: size, color: color, roll: true, fit: false),
            if (note != null) ...[
              const SizedBox(width: Space.x2),
              Text(
                note,
                style: type.label.copyWith(
                  color: over ? color : t.fgMuted,
                  fontWeight: over ? FontWeight.w600 : FontWeight.w500,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The rest that goes on after the session is left: a small glass pill, tapped to go back.
class RestPill extends StatelessWidget {
  const RestPill({super.key, required this.onOpen});

  final void Function(String workout) onOpen;

  /// The room it takes above the tab bar.
  static const height = Targets.min + Space.x2;

  static bool shows(AppState app) => app.rest != null;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final rest = app.rest;
    if (rest == null) return const SizedBox.shrink();
    final t = context.tokens;
    final planned = rest.planned;
    return Pressable(
      key: const Key('rest-pill'),
      onTap: () => onOpen(rest.workout),
      borderRadius: BorderRadius.circular(Radii.pill),
      semanticLabel: app.s.ss('restBackTo'),
      excludeChildSemantics: true,
      child: GlassSurface(
        floating: true,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Targets.min),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.x5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (planned != null) ...[
                  EverySecond(
                    builder: (context) {
                      final now = app.nowMs();
                      return SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          value: (rest.secondsAt(now) / planned).clamp(0.0, 1.0),
                          strokeWidth: 2,
                          color: restColor(t, restPhase(rest, now)),
                          backgroundColor: t.borderSubtle,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: Space.x3),
                ],
                RestClock(rest: rest, size: NumSize.inline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
