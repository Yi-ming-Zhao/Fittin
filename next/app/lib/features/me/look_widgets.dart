/// The palettes as something to touch: dots on the hub, tiles on Appearance.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../design/design.dart';
import 'me_strings.dart';

/// A palette of the app or of the lifter, ready to draw.
typedef Look = ({String key, String name, FittinTheme theme});

List<Look> builtInLooks(Strings s) => [
  for (final id in FittinPaletteRegistry.ids)
    (
      key: id.storageKey,
      name: s.t('palette_${id.storageKey}'),
      theme: FittinPaletteRegistry.themeOf(id),
    ),
];

List<Look> ownLooks(DesignController design) => [
  for (final own in design.customPalettes)
    (key: own.id, name: own.name, theme: design.themeOf(own)),
];

/// The name of the palette in use.
String paletteName(BuildContext context) {
  final app = context.app;
  final key = context.tokens.key;
  final all = [...builtInLooks(app.s), ...ownLooks(app.design)];
  return all.where((look) => look.key == key).firstOrNull?.name ?? '';
}

/// Every palette as its canvas with its accent on it. A tap puts it on.
class PaletteDots extends StatelessWidget {
  const PaletteDots({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final looks = [...builtInLooks(app.s), ...ownLooks(app.design)];
    final key = context.tokens.key;
    return SizedBox(
      height: Targets.min,
      child: ListView(
        key: const Key('palette-dots'),
        scrollDirection: Axis.horizontal,
        padding: padding,
        children: [
          for (final look in looks)
            Pressable(
              key: Key('dot-${look.key}'),
              onTap: () => app.design.setPalette(look.key),
              haptic: Haptic.selection,
              overlay: false,
              pressedScale: 0.9,
              selected: look.key == key,
              semanticLabel: look.name,
              excludeChildSemantics: true,
              child: SizedBox.square(
                dimension: Targets.min,
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(36),
                    painter: _DotPainter(
                      look.theme,
                      ring: look.key == key ? context.tokens.accent : null,
                      line: context.tokens.border,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.theme, {required this.ring, required this.line});

  final FittinTheme theme;

  /// Around the one in use.
  final Color? ring;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final inner = ring == null ? radius - 1 : radius - 4;
    canvas.drawCircle(center, inner, Paint()..color = theme.bg);
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: inner)))
      // The accent rises over the canvas like a sun over a hill.
      ..drawCircle(
        center.translate(inner * 0.36, inner * 0.36),
        inner * 0.72,
        Paint()..color = theme.accent,
      )
      ..restore()
      ..drawCircle(
        center,
        inner,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    if (ring == null) return;
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..color = ring!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.theme != theme || old.ring != ring || old.line != line;
}

/// The palettes as tiles, two in a row.
class PaletteGrid extends StatelessWidget {
  const PaletteGrid({super.key, required this.looks, this.last});

  final List<Look> looks;

  /// After the tiles: the way to make one.
  final Widget? last;

  @override
  Widget build(BuildContext context) {
    final design = context.app.design;
    final key = context.tokens.key;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = Space.cardGap;
        final width = (box.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: Space.x4,
          children: [
            for (final look in looks)
              SizedBox(
                width: width,
                child: PaletteTile(
                  key: Key('palette-${look.key}'),
                  theme: look.theme,
                  name: look.name,
                  selected: look.key == key,
                  width: null,
                  onTap: () => design.setPalette(look.key),
                ),
              ),
            if (last != null) SizedBox(width: width, child: last),
          ],
        );
      },
    );
  }
}
