/// The first moment (1.6 `startup_splash_screen.dart`): the bar, and the plates slide on
/// while the core opens the training data. The app does not wait for the drawing: as soon
/// as the core has answered, the first screen is there.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import 'state.dart';

class StartingScreen extends StatefulWidget {
  const StartingScreen({super.key});

  @override
  State<StartingScreen> createState() => _StartingScreenState();
}

class _StartingScreenState extends State<StartingScreen> with SingleTickerProviderStateMixin {
  late final _plates = AnimationController(vsync: this);

  /// Words only when it takes longer than usual: a line that flashes says nothing.
  bool _slow = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () => setState(() => _slow = true));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_plates.isAnimating || _plates.isCompleted) return;
    _plates.duration = Motion.of(context, const Duration(milliseconds: 700));
    _plates.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _plates.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      type: MaterialType.transparency,
      child: FittinCanvas(
        child: Semantics(
          label: context.s.t('starting'),
          excludeSemantics: true,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // In the middle of the screen, where the web page drew the bar before.
              AnimatedBuilder(
                animation: _plates,
                builder: (context, _) => FittinMark(width: 176, progress: _plates.value),
              ),
              Transform.translate(offset: const Offset(0, 68), child: const Wordmark(size: 26)),
              Transform.translate(
                offset: const Offset(0, 112),
                child: AnimatedOpacity(
                  opacity: _slow ? 1 : 0,
                  duration: Motion.of(context, Motion.card),
                  child: Text(
                    context.s.t('starting'),
                    style: context.type.label.copyWith(color: t.fgMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The barbell of the app: brass, the second colour of the palette, and steel.
class FittinMark extends StatelessWidget {
  const FittinMark({super.key, required this.width, this.progress = 1});

  final double width;

  /// 0: the bar alone. 1: all plates are on.
  final double progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * 72 / 176),
      painter: _MarkPainter(context.tokens, progress),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.t, this.progress);

  final FittinTheme t;
  final double progress;

  /// From the inside out, in a drawing 176 wide: how far from the middle, how wide and tall.
  static const _plates = [(53.0, 10.0, 39.0), (64.0, 8.0, 31.0), (73.0, 6.0, 23.0)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 176);
    const middle = Offset(88, 36);
    canvas.drawLine(
      const Offset(12, 36),
      const Offset(164, 36),
      Paint()
        ..color = t.fgDim
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    void box(double x, double width, double height, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: middle.translate(x, 0), width: width, height: height),
        Radius.circular(width / 2),
      ),
      Paint()..color = color,
    );
    for (final side in const [-1.0, 1.0]) {
      box(side * 42, 7, 25, t.fg);
      for (final (i, (x, width, height)) in _plates.indexed) {
        // One after the other, the inner one first, each from the end of the bar.
        final own = Curves.easeOutCubic.transform(((progress * 1.7) - i * 0.35).clamp(0, 1));
        if (own == 0) continue;
        final color = [t.accent, t.chartSeries[1], t.fgMuted][i];
        box(side * (x + (1 - own) * 26), width, height, color.withValues(alpha: own));
      }
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.progress != progress || old.t != t;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Text(
    'FITTIN',
    textScaler: TextScaler.noScaling,
    style: context.type.title.copyWith(fontSize: size, height: 1, letterSpacing: size * 0.18),
  );
}
