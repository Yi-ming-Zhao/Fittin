/// The set card and the two behind it (1.6 `_CardSetStack`). Swipe up logs the set, down
/// skips it, left and right go to the next and the previous one; the thresholds are 1.6's.
/// A card that is done flies off as it was, on top, while the next one is already current
/// under it and rises into place: the screen never waits for the core.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'rest.dart';
import 'session_logic.dart';
import 'session_screen.dart';
import 'session_strings.dart';
import 'set_card.dart';

enum SwipeDirection { up, down, left, right }

class SetCardStack extends StatefulWidget {
  const SetCardStack({super.key, required this.state, required this.view, required this.current});

  final SessionState state;
  final WorkoutView view;
  final Found? current;

  @override
  State<SetCardStack> createState() => SetCardStackState();
}

class SetCardStackState extends State<SetCardStack> with TickerProviderStateMixin {
  // 1.6 `active_session_screen.dart`, unchanged.
  static const _commitDistance = 56.0;
  static const _commitVelocity = 700.0;
  static const _axisLockDistance = 18.0;
  static const _axisDominance = 1.15;
  static const _flyOut = Duration(milliseconds: 140);

  /// How far the card behind peeks out below the one before it.
  static const _peek = 8.0;

  Offset _drag = Offset.zero;
  Axis? _axis;

  /// The way back after a swipe that was not far enough.
  late final _spring = AnimationController.unbounded(vsync: this);
  Offset _from = Offset.zero;

  /// The card that is leaving, as it was, and how it goes.
  late final _fly = AnimationController(vsync: this, duration: _flyOut);
  Widget? _flying;
  Offset _flyFrom = Offset.zero;
  SwipeDirection _flyTo = SwipeDirection.up;

  /// The next card coming forward.
  late final _rise = AnimationController(vsync: this, duration: Motion.card, value: 1);
  bool _fromAbove = false;

  /// The end of the rest that is over, when its timer has gone off here.
  double? _overEnd;
  double? _watched;
  Timer? _watch;

  @override
  void initState() {
    super.initState();
    _spring.addListener(() => setState(() => _drag = _from * (1 - _spring.value)));
  }

  @override
  void dispose() {
    _watch?.cancel();
    _spring.dispose();
    _fly.dispose();
    _rise.dispose();
    super.dispose();
  }

  // ---- Moving ----

  /// The next card comes forward from the stack, or ([fromAbove], after an undo) the last
  /// one comes back down from where it flew.
  void rise({bool fromAbove = false}) {
    if (Motion.off(context)) return;
    _fromAbove = fromAbove;
    _rise.duration = Motion.card;
    _rise.forward(from: 0);
  }

  /// Does what a swipe to [direction] does, the card flying off that way. Used by the
  /// swipes and by the buttons on the card.
  void commit(SwipeDirection direction) {
    final now = widget.current;
    if (now == null) return;
    final state = widget.state;
    if (!_can(direction, now)) return _back();
    if (direction == SwipeDirection.up && !state.readyToLog(now)) {
      _back();
      unawaited(state.askThenLog(now));
      return;
    }
    if (!Motion.off(context)) {
      final flying = _card(now, frozen: true);
      setState(() {
        _flying = flying;
        _flyFrom = _drag;
        _flyTo = direction;
      });
      // A tap has the whole way to go, a swipe is under way already.
      _fly.duration = _drag == Offset.zero ? Motion.small : _flyOut;
      _fly.forward(from: 0).whenCompleteOrCancel(() {
        if (mounted && !_fly.isAnimating) setState(() => _flying = null);
      });
      rise();
    }
    setState(() {
      _spring.stop();
      _drag = Offset.zero;
      _axis = null;
    });
    switch (direction) {
      case SwipeDirection.up:
        HapticFeedback.lightImpact();
        unawaited(state.logCurrent());
      case SwipeDirection.down:
        HapticFeedback.selectionClick();
        unawaited(state.skipSet());
      case SwipeDirection.left:
        state.go(1);
      case SwipeDirection.right:
        state.go(-1);
    }
  }

  bool _can(SwipeDirection direction, Found now) => switch (direction) {
    SwipeDirection.up => now.set.done == null || widget.state.neighbourOf(1) != null,
    SwipeDirection.down => isOpen(now.set),
    SwipeDirection.left => widget.state.neighbourOf(1) != null,
    SwipeDirection.right => widget.state.neighbourOf(-1) != null,
  };

  void _back() {
    _axis = null;
    if (_drag == Offset.zero) return;
    if (Motion.off(context)) return setState(() => _drag = Offset.zero);
    _from = _drag;
    _spring.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 520, damping: 32),
        0,
        1,
        0,
        snapToEnd: true,
      ),
    );
  }

  void _start(DragStartDetails _) {
    _spring.stop();
    _axis = null;
  }

  void _update(DragUpdateDetails details) {
    final candidate = _drag + details.delta;
    final axis = _axis ?? _dominant(candidate, _axisLockDistance);
    setState(() {
      _axis = axis;
      _drag = switch (axis) {
        Axis.horizontal => Offset(candidate.dx, 0),
        Axis.vertical => Offset(0, candidate.dy),
        null => candidate,
      };
    });
  }

  void _end(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond;
    final axis = _axis ?? _dominant(velocity, _commitVelocity) ?? _dominant(_drag, 0);
    if (axis == null) return _back();
    final horizontal = axis == Axis.horizontal;
    final distance = horizontal ? _drag.dx : _drag.dy;
    final speed = horizontal ? velocity.dx : velocity.dy;
    if (distance.abs() < _commitDistance && speed.abs() < _commitVelocity) return _back();
    final way = distance.abs() >= _commitDistance ? distance : speed;
    commit(
      horizontal
          ? (way < 0 ? SwipeDirection.left : SwipeDirection.right)
          : (way < 0 ? SwipeDirection.up : SwipeDirection.down),
    );
  }

  static Axis? _dominant(Offset value, double least) {
    final horizontal = value.dx.abs(), vertical = value.dy.abs();
    if (horizontal < least && vertical < least) return null;
    if (horizontal > vertical * _axisDominance) return Axis.horizontal;
    if (vertical > horizontal * _axisDominance) return Axis.vertical;
    return null;
  }

  // ---- The rest ----

  /// The running rest of this workout, and whether it is over. The end is watched here so
  /// the card changes the moment it comes.
  (RestTimer?, bool) _rest(AppState app) {
    final rest = app.rest?.workout == widget.view.id ? app.rest : null;
    if (rest?.end != _watched) {
      _watch?.cancel();
      _watched = rest?.end;
      final left = rest == null ? 0.0 : restLeft(rest);
      if (rest != null && left > 0) {
        _watch = Timer(Duration(milliseconds: (left * 1000).ceil()), () {
          if (mounted) setState(() => _overEnd = rest.end);
        });
      }
    }
    return (rest, rest != null && (_overEnd == rest.end || restLeft(rest) <= 0));
  }

  // ---- Drawing ----

  Widget _card(Found now, {bool frozen = false, RestTimer? rest, bool over = false}) => SetCardBody(
    key: frozen ? null : const Key('set-panel'),
    state: widget.state,
    view: widget.view,
    found: now,
    rpe: widget.state.rpeOf(now.set),
    rest: frozen ? null : rest,
    restOver: over,
    onDone: () => commit(SwipeDirection.up),
    onSkip: () => commit(SwipeDirection.down),
  );

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final now = widget.current;
    if (now == null) return NoSetCard(state: widget.state, view: widget.view);
    final (rest, over) = _rest(app);
    final way = _way(_drag);
    final allowed = way != null && _can(way, now);
    final progress = allowed ? (_drag.distance / _commitDistance).clamp(0.0, 1.0) : 0.0;
    final behind = _behind(now);
    final all = orderedSets(widget.view);
    final at = all.indexWhere((found) => found.set.id == now.set.id) + 1;

    CustomSemanticsAction action(String key) => CustomSemanticsAction(label: s.ss(key));
    return LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (var depth = behind.length; depth >= 1; depth--)
            AnimatedBuilder(
              animation: _rise,
              builder: (context, child) {
                // The stack moves up one place as the first card comes forward.
                final risen = _fromAbove ? 1.0 : Motion.enter.transform(_rise.value);
                final place = depth + (1 - risen) - progress * 0.4;
                return Positioned(
                  left: 9 * place,
                  right: 9 * place,
                  top: 24 * place,
                  bottom: 2 * _peek - _peek * place,
                  child: Opacity(opacity: (1.15 - 0.3 * place).clamp(0.0, 1.0), child: child),
                );
              },
              child: BackCard(view: widget.view, found: behind[depth - 1], from: now.entry.id),
            ),
          Positioned.fill(
            bottom: 2 * _peek,
            child: AnimatedBuilder(
              animation: _rise,
              builder: (context, child) {
                final risen = Motion.enter.transform(_rise.value);
                if (risen >= 1) return child!;
                if (_fromAbove) {
                  return Transform.translate(
                    offset: Offset(0, -box.maxHeight * 0.4 * (1 - risen)),
                    child: Opacity(opacity: risen.clamp(0.0, 1.0), child: child),
                  );
                }
                return Transform.translate(
                  offset: Offset(0, _peek * (1 - risen)),
                  child: Transform.scale(scale: 0.95 + 0.05 * risen, child: child),
                );
              },
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: s.ss('cardSemantics', {'i': at}),
                customSemanticsActions: {
                  if (_can(SwipeDirection.up, now))
                    action('logSet'): () => commit(SwipeDirection.up),
                  if (_can(SwipeDirection.down, now))
                    action('skipSetLong'): () => commit(SwipeDirection.down),
                  if (_can(SwipeDirection.left, now))
                    action('stampNext'): () => commit(SwipeDirection.left),
                  if (_can(SwipeDirection.right, now))
                    action('stampPrevious'): () => commit(SwipeDirection.right),
                },
                child: GestureDetector(
                  key: const Key('set-card'),
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onPanStart: _start,
                  onPanUpdate: _update,
                  onPanEnd: _end,
                  onPanCancel: _back,
                  child: _moved(
                    _drag,
                    _Frame(
                      tint: way == null
                          ? null
                          : Color.lerp(t.borderHi, _gestureColor(t, way), progress),
                      ring: rest == null ? null : RestRing(rest: rest, over: over),
                      stamp: way == null || !allowed ? null : _Stamp(way: way, progress: progress),
                      child: _card(now, rest: rest, over: over),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_flying != null)
            Positioned.fill(
              bottom: 2 * _peek,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _fly,
                    builder: (context, child) {
                      final x = Motion.leave.transform(_fly.value);
                      final size = MediaQuery.sizeOf(context);
                      final end = switch (_flyTo) {
                        SwipeDirection.up => Offset(0, -size.height),
                        SwipeDirection.down => Offset(0, size.height),
                        SwipeDirection.left => Offset(-size.width * 1.25, 0),
                        SwipeDirection.right => Offset(size.width * 1.25, 0),
                      };
                      return _moved(Offset.lerp(_flyFrom, end, x)!, child!);
                    },
                    child: _Frame(
                      tint: _gestureColor(t, _flyTo),
                      stamp: _Stamp(way: _flyTo, progress: 1),
                      child: _flying!,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The card at [offset], turning a little when it goes sideways (1.6).
  static Widget _moved(Offset offset, Widget child) => Transform(
    alignment: Alignment.center,
    transform: Matrix4.translationValues(
      offset.dx,
      offset.dy + (offset.dx.abs() / 42).clamp(0, 5),
      0,
    )..rotateZ(offset.dx / 1650),
    child: child,
  );

  /// The two sets that come after [now].
  List<Found> _behind(Found now) {
    final all = orderedSets(widget.view);
    final at = all.indexWhere((found) => found.set.id == now.set.id);
    return [
      for (var i = at + 1; i < all.length && i <= at + 2; i++) all[i],
    ];
  }

  static SwipeDirection? _way(Offset drag) {
    if (drag == Offset.zero) return null;
    if (drag.dx.abs() > drag.dy.abs()) {
      return drag.dx < 0 ? SwipeDirection.left : SwipeDirection.right;
    }
    return drag.dy < 0 ? SwipeDirection.up : SwipeDirection.down;
  }
}

Color _gestureColor(FittinTheme t, SwipeDirection way) => switch (way) {
  SwipeDirection.up => t.gestureLog,
  SwipeDirection.down => t.gestureSkip,
  _ => t.gestureNavigate,
};

/// The glass of the card with 1.6's warm slope of light, its hairline (which takes the
/// colour of a gesture), the rest's ring and a gesture's stamp.
class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.tint, this.ring, this.stamp});

  final Widget child;
  final Color? tint;
  final Widget? ring;
  final Widget? stamp;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const shape = BorderRadius.all(Radius.circular(Radii.setCard));
    return Stack(
      fit: StackFit.expand,
      children: [
        GlassSurface(
          floating: true,
          borderRadius: shape,
          tint: tint ?? t.borderHi,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  t.surfaceHi.withValues(alpha: 0.5),
                  t.surfaceSolid.withValues(alpha: 0.3),
                  t.bgDeep.withValues(alpha: 0.5),
                ],
                stops: const [0, 0.5, 1],
              ),
            ),
            child: child,
          ),
        ),
        if (ring != null) Positioned.fill(child: ring!),
        if (stamp != null) Positioned.fill(child: IgnorePointer(child: stamp!)),
      ],
    );
  }
}

/// LOG, SKIP, NEXT or PREVIOUS on the card, fading in as it is dragged, near the edge that
/// follows the finger, where the card stays in sight longest.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.way, required this.progress});

  final SwipeDirection way;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final color = _gestureColor(t, way);
    final (key, icon, align) = switch (way) {
      SwipeDirection.up => ('stampLog', Icons.check_rounded, const Alignment(0, 0.45)),
      SwipeDirection.down => ('stampSkip', Icons.redo_rounded, const Alignment(0, -0.6)),
      SwipeDirection.left => ('stampNext', Icons.arrow_back_rounded, const Alignment(0.7, 0)),
      SwipeDirection.right => (
        'stampPrevious',
        Icons.arrow_forward_rounded,
        const Alignment(-0.7, 0),
      ),
    };
    return ExcludeSemantics(
      child: Opacity(
        opacity: progress,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.setCard),
            color: t.bgDeep.withValues(alpha: t.isDark ? 0.45 : 0.3),
          ),
          child: Align(
            alignment: align,
            child: Transform.scale(
              scale: 0.86 + 0.14 * progress,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.x5, vertical: Space.x3),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(color.withValues(alpha: 0.12), t.bgDeep),
                  borderRadius: BorderRadius.circular(Radii.pill),
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 22, color: color),
                    const SizedBox(width: Space.x2),
                    Text(
                      context.s.ss(key),
                      key: Key('stamp-${way.name}'),
                      style: type.heading.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                        letterSpacing: type.zh ? 0 : 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A set that waits behind the current one: only its edge shows until the front card goes.
class BackCard extends StatelessWidget {
  const BackCard({super.key, required this.view, required this.found, required this.from});

  final WorkoutView view;
  final Found found;

  /// The exercise of the card in front.
  final String from;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(Space.card, Space.x4, Space.card, 0),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: t.surfaceSolid,
          borderRadius: BorderRadius.circular(Radii.setCard),
          border: Border.all(color: t.border, width: math.max(hairline(context), 0.75)),
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  found.entry.id == from
                      ? pillText(s, found.entry, found.set)
                      : found.entry.exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(color: t.fgMuted),
                ),
              ),
              Text(
                shortAim(found.set, bodyweight: s.ss('bw')),
                style: type.numInline.copyWith(color: t.fgDim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
