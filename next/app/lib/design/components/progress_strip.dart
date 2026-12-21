/// A thin progress bar: `accent` on `borderSubtle`, 3 px, rounded. Moves over 320 ms.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';

class ProgressStrip extends StatelessWidget {
  const ProgressStrip({
    super.key,
    required this.value,
    this.height = 3,
    this.color,
    this.semanticsLabel,
  });

  /// 0 to 1.
  final double value;
  final double height;
  final Color? color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final share = value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticsLabel,
      value: '${(share * 100).round()} %',
      child: SizedBox(
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: share),
          duration: Motion.of(context, Motion.card),
          curve: Motion.enter,
          builder: (context, value, _) => CustomPaint(
            size: Size.infinite,
            painter: _StripPainter(value, t.borderSubtle, color ?? t.accent),
          ),
        ),
      ),
    );
  }
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.value, this.track, this.fill);

  final double value;
  final Color track, fill;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, radius), Paint()..color = track);
    if (value <= 0) return;
    final width = (size.width * value).clamp(size.height, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, width, size.height), radius),
      Paint()..color = fill,
    );
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.value != value || old.track != track || old.fill != fill;
}
