/// What a screen shows while it loads: hairline cards with blocks the size of the content
/// to come, under a slow shimmer of `surfaceHi` (1.2 s). Still when animations are off.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';

/// One block of a skeleton.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, required this.height, this.radius = 6});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.off(context)) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = t.surfaceHi.withValues(alpha: t.isDark ? 0.55 : 0.9);
    final shine = Color.lerp(t.surfaceHi, t.fg, t.isDark ? 0.06 : 0.03)!;
    return Semantics(
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _shimmer,
        builder: (context, _) {
          final x = -1.6 + _shimmer.value * 3.2;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment(x - 0.6, 0),
                end: Alignment(x + 0.6, 0),
                colors: [base, shine, base],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A card of skeleton lines, the shape of a list row or a card that is loading.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    super.key,
    this.lines = const [0.42, 0.86, 0.64],
    this.leading = false,
    this.height,
  });

  /// The width of each line as a share of the card's.
  final List<double> lines;

  /// A square block on the left (a date block, an icon).
  final bool leading;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: height,
      padding: const EdgeInsets.all(Space.card),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: t.borderSubtle, width: hairline(context)),
      ),
      child: Row(
        children: [
          if (leading) ...[
            const Skeleton(width: 40, height: 40, radius: Radii.inner),
            const SizedBox(width: Space.x4),
          ],
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < lines.length; i++) ...[
                    if (i > 0) const SizedBox(height: Space.x3),
                    Skeleton(width: box.maxWidth * lines[i], height: i == 0 ? 10 : 14),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
