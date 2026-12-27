/// The kinds of sets (1.6 "Training set guide"): what each is for, with a small drawing of
/// how heavy its sets are.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../design/design.dart';
import 'me_strings.dart';

/// How heavy the sets of a kind are, from 0 to 1. The ones it is about are in the accent.
class _Shape {
  const _Shape(this.sets, {required this.about, this.open = false});

  final List<double> sets;
  final Set<int> about;

  /// The last set is as many reps as possible.
  final bool open;
}

const _kinds = <(String, _Shape)>[
  ('straight', _Shape([0.8, 0.8, 0.8, 0.8], about: {0, 1, 2, 3})),
  ('top', _Shape([1, 0.72, 0.72, 0.72], about: {0})),
  ('backoff', _Shape([1, 0.72, 0.72, 0.72], about: {1, 2, 3})),
  ('amrap', _Shape([0.8, 0.8, 0.8, 0.8], about: {3}, open: true)),
  ('warmup', _Shape([0.28, 0.45, 0.62, 0.9], about: {0, 1, 2})),
];

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ms('training'),
          title: s.ms('guide'),
          subtitle: s.ms('guideSub'),
        ),
        for (final (i, (kind, shape)) in _kinds.indexed) ...[
          if (i > 0) const SizedBox(height: Space.cardGap),
          FittinCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: CustomPaint(size: const Size(76, 64), painter: _SetsPainter(shape, t)),
                ),
                const SizedBox(width: Space.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.ms('g_$kind'), style: type.title.copyWith(fontSize: 22, height: 1.2)),
                      const SizedBox(height: 6),
                      Text(s.ms('g_${kind}Body'), style: type.body.copyWith(color: t.fgDim)),
                      const SizedBox(height: 6),
                      Text(
                        s.ms('g_${kind}Eg'),
                        style: type.label.copyWith(
                          color: t.fg,
                          fontFeatures: type.numInline.fontFeatures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SetsPainter extends CustomPainter {
  _SetsPainter(this.shape, this.t);

  final _Shape shape;
  final FittinTheme t;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 6.0;
    final width = (size.width - gap * (shape.sets.length - 1)) / shape.sets.length;
    for (final (i, load) in shape.sets.indexed) {
      final left = i * (width + gap);
      final top = size.height * (1 - load);
      final bar = RRect.fromLTRBR(left, top, left + width, size.height, const Radius.circular(3));
      final about = shape.about.contains(i);
      canvas.drawRRect(bar, Paint()..color = about ? t.accent : t.fg.withValues(alpha: 0.14));
      if (about && shape.open) {
        // As many reps as possible: it goes on, nobody knows how far.
        final center = left + width / 2;
        final line = Paint()
          ..color = t.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(Offset(center - 4, top - 7), Offset(center + 4, top - 7), line)
          ..drawLine(Offset(center, top - 11), Offset(center, top - 3), line);
      }
    }
  }

  @override
  bool shouldRepaint(_SetsPainter old) => old.t != t;
}
