/// The rest between sets as the session shows it: the ring around the set card, the
/// countdown in the card's head, the chips under the thumb, and the pill above the tab bar
/// when the session is left. The rest itself (its end, the beep) is [AppState]'s.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../design/design.dart';
import 'session_strings.dart';
import 'slot_button.dart';

/// Seconds left of [rest]; negative once it is over.
double restLeft(RestTimer rest) => (rest.end - DateTime.now().millisecondsSinceEpoch) / 1000;

/// Builds again five times a second with the seconds left.
class RestClock extends StatefulWidget {
  const RestClock({super.key, required this.rest, required this.builder});

  final RestTimer rest;
  final Widget Function(BuildContext context, double left) builder;

  @override
  State<RestClock> createState() => _RestClockState();
}

class _RestClockState extends State<RestClock> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, restLeft(widget.rest));
}

/// Follows the rest of [workout]: which one runs, if any, and whether it is over. Its end
/// has a timer of its own here, so what shows changes the moment it comes.
class RestWatch extends StatefulWidget {
  const RestWatch({super.key, required this.workout, required this.builder});

  final String workout;
  final Widget Function(BuildContext context, RestTimer? rest, bool over) builder;

  @override
  State<RestWatch> createState() => _RestWatchState();
}

class _RestWatchState extends State<RestWatch> {
  double? _watched;
  double? _over;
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
    if (rest?.end != _watched) {
      _timer?.cancel();
      _watched = rest?.end;
      final left = rest == null ? 0.0 : restLeft(rest);
      if (rest != null && left > 0) {
        _timer = Timer(Duration(milliseconds: (left * 1000).ceil()), () {
          if (mounted) setState(() => _over = rest.end);
        });
      }
    }
    final over = rest != null && (_over == rest.end || restLeft(rest) <= 0);
    return widget.builder(context, rest, over);
  }
}

/// The line around the card that runs down to the middle of its top edge; whole and in
/// `success` once the rest is over.
class RestRing extends StatelessWidget {
  const RestRing({super.key, required this.rest, required this.over});

  final RestTimer rest;
  final bool over;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IgnorePointer(
      child: RestClock(
        rest: rest,
        builder: (context, left) {
          final done = over || left <= 0;
          final share = rest.seconds <= 0 ? 0.0 : (left / rest.seconds).clamp(0.0, 1.0);
          return CustomPaint(
            painter: _RingPainter(
              share: done ? 1 : share,
              color: done ? t.success : t.accent,
              track: t.borderSubtle,
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.share, required this.color, required this.track});

  final double share;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 2.0;
    final w = size.width - width, h = size.height - width;
    if (w <= 0 || h <= 0) return;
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
      old.share != share || old.color != color || old.track != track;
}

/// "Rest 2:45" in the head of the card.
class RestHead extends StatelessWidget {
  const RestHead({super.key, required this.rest, required this.over, this.menu});

  final RestTimer rest;
  final bool over;

  /// The set's own menu, which stays while the rest has the head.
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return RestClock(
      rest: rest,
      builder: (context, left) {
        final done = over || left <= 0;
        final time = done ? '+${clock((-left).floor())}' : clock(left.ceil());
        return Row(
          key: const Key('rest'),
          children: [
            Expanded(
              child: Eyebrow(
                s.ss(done ? 'restOverLabel' : 'restLabel'),
                color: done ? t.success : t.accent,
              ),
            ),
            BigNum(time, roll: !done, color: done ? t.success : null, align: Alignment.centerRight),
            if (done)
              Padding(
                padding: const EdgeInsets.only(left: Space.x1),
                child: Pressable(
                  onTap: context.appRead.stopRest,
                  tooltip: s.ss('restDismiss'),
                  semanticLabel: s.ss('restDismiss'),
                  overlay: false,
                  child: SizedBox.square(
                    dimension: 40,
                    child: Icon(Icons.close_rounded, size: 20, color: t.fgMuted),
                  ),
                ),
              ),
            ?menu,
          ],
        );
      },
    );
  }
}

/// "+30 s" and "Skip rest", 56 px tall, where the thumb is.
class RestActions extends StatelessWidget {
  const RestActions({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.appRead;
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: SlotButton(
            key: const Key('rest-plus'),
            label: s.ss('restPlus'),
            onPressed: () => app.addRest(30),
          ),
        ),
        const SizedBox(width: Space.x2),
        Expanded(
          child: SlotButton(
            key: const Key('rest-skip'),
            label: s.ss('restSkip'),
            onPressed: app.stopRest,
          ),
        ),
      ],
    );
  }
}

/// The rest that goes on after the session is left: a small glass pill, tapped to go back.
class RestPill extends StatelessWidget {
  const RestPill({super.key, required this.onOpen});

  final void Function(String workout) onOpen;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final rest = app.rest;
    if (rest == null || !(app.home?.open.any((card) => card.id == rest.workout) ?? false)) {
      return const SizedBox.shrink();
    }
    final s = app.s;
    final t = context.tokens;
    final type = context.type;
    return RestClock(
      rest: rest,
      builder: (context, left) {
        final over = left <= 0;
        final ink = over ? t.success : t.accent;
        return Pressable(
          key: const Key('rest-pill'),
          onTap: () => onOpen(rest.workout),
          borderRadius: BorderRadius.circular(Radii.pill),
          semanticLabel: s.ss('restBackTo'),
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
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        value: over || rest.seconds <= 0
                            ? 1
                            : (left / rest.seconds).clamp(0.0, 1.0),
                        strokeWidth: 2,
                        color: ink,
                        backgroundColor: t.borderSubtle,
                      ),
                    ),
                    const SizedBox(width: Space.x3),
                    Text(
                      s.ss(over ? 'restOverLabel' : 'restLabel'),
                      style: type.label.copyWith(color: t.fgDim),
                    ),
                    if (!over) ...[
                      const SizedBox(width: Space.x2),
                      Text(clock(left.ceil()), style: type.numInline),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
