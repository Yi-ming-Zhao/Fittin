/// The background of every root screen: a deep vertical gradient and two soft glows that
/// stay put while content scrolls (DESIGN.md §2 Canvas).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';

class FittinCanvas extends StatelessWidget {
  const FittinCanvas({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final background = LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth.isFinite ? box.maxWidth : 400.0;
        final height = box.maxHeight.isFinite ? box.maxHeight : 800.0;
        // The radii are in the shorter side's terms so a wide window keeps soft glows.
        final aspect = height / width;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [t.bgDeep, t.bg, Color.lerp(t.bg, t.bgDeep, 0.48)!],
              stops: const [0, 0.42, 1],
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1, -1),
                radius: 0.9 * (aspect >= 1 ? 1 : 1 / aspect),
                colors: [t.glowTop, t.glowTop.withValues(alpha: 0)],
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-1, 1),
                  radius: 0.8 * (aspect >= 1 ? 1 : 1 / aspect),
                  colors: [t.glowBottom, t.glowBottom.withValues(alpha: 0)],
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: RepaintBoundary(child: background)),
        ?child,
      ],
    );
  }
}
