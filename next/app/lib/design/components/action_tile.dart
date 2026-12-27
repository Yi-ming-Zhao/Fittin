/// Things to do, as a grid of four tiles in a row (three where a word would break): an icon over a word or two. A tile that
/// cannot be used now stays in its place, dimmed, so a thumb finds every tile again.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;

  /// Null: dimmed.
  final VoidCallback? onTap;

  /// There is something behind it already (a note): the icon in the accent.
  final bool active;

  static const double height = 76;

  static TextStyle _style(BuildContext context) =>
      context.type.label.copyWith(fontSize: 12, height: 1.2);

  static TextScaler _scaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);

  /// The label stands in two lines of a tile [width] wide, without breaking a word.
  bool _fits(BuildContext context, double width) {
    final room = width - 2 * Space.x1 - 2;
    final painter = TextPainter(
      text: TextSpan(text: label, style: _style(context)),
      textDirection: Directionality.of(context),
      textScaler: _scaler(context),
      maxLines: 2,
    )..layout(maxWidth: room);
    final fits = !painter.didExceedMaxLines && painter.minIntrinsicWidth <= room;
    painter.dispose();
    return fits;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    const shape = BorderRadius.all(Radius.circular(Radii.card));
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: shape,
      pressedScale: 0.96,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: Container(
        constraints: BoxConstraints(
          minHeight: MediaQuery.textScalerOf(context).scale(height).clamp(height, height * 1.3),
        ),
        padding: const EdgeInsets.symmetric(horizontal: Space.x1, vertical: Space.x2),
        decoration: BoxDecoration(
          borderRadius: shape,
          border: Border.all(color: enabled ? t.border : t.borderSubtle, width: hairline(context)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: !enabled
                  ? t.fgFaint.withValues(alpha: 0.6)
                  : active
                  ? t.accent
                  : t.fgDim,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              textScaler: _scaler(context),
              style: _style(context)
                  .copyWith(color: enabled ? t.fg : t.fgFaint.withValues(alpha: 0.75)),
            ),
          ],
        ),
      ),
    );
  }
}

class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, required this.tiles});

  final List<ActionTile> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final four = (box.maxWidth - 3 * Space.x2) / 4;
      return _rows(tiles.every((tile) => tile._fits(context, four)) ? 4 : 3);
    },
  );

  Widget _rows(int across) => Column(
    children: [
      for (var row = 0; row < tiles.length; row += across) ...[
        if (row > 0) const SizedBox(height: Space.x2),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = row; i < row + across; i++) ...[
                if (i > row) const SizedBox(width: Space.x2),
                Expanded(child: i < tiles.length ? tiles[i] : const SizedBox.shrink()),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}
