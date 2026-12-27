/// A group's eyebrow, 32 px below what is above it, with an optional link on the right
/// ("View all ›"). The link's touch area is 48 px tall without moving the eyebrow.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'eyebrow.dart';
import 'pressable.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.link,
    this.onLink,
    this.linkKey,
    this.trailing,
    this.top = Space.section,
  });

  final String text;
  final String? link;
  final VoidCallback? onLink;
  final Key? linkKey;

  /// Quiet text on the right instead of a link (e.g. "12 sessions · 96 t").
  final String? trailing;
  final double top;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final t = context.tokens;
    final line = type.eyebrow.fontSize! * type.eyebrow.height!;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final eyebrowHeight = line * scale;
    // The eyebrow sits [top] below the previous block and 12 above the next one.
    final height = top + eyebrowHeight + Space.x3;
    final linkHeight = (13 * scale).clamp(18.0, double.infinity);
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: link == null && trailing == null ? 0 : 120,
            top: top,
            child: Semantics(header: true, child: Eyebrow(text)),
          ),
          if (trailing != null)
            Positioned(
              right: 0,
              top: top + (eyebrowHeight - 16 * scale) / 2,
              child: Text(
                trailing!,
                style: type.label.copyWith(color: t.fgMuted, height: 16 / 13),
              ),
            ),
          if (link != null)
            Positioned(
              right: -Space.x2,
              bottom: 0,
              height: Targets.min,
              child: Pressable(
                key: linkKey,
                onTap: onLink,
                overlay: false,
                pressedScale: 0.97,
                semanticLabel: link,
                excludeChildSemantics: true,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: Space.x3,
                    right: Space.x2,
                    // The link's centre on the eyebrow's centre: the touch area reaches
                    // up into the gap above, not down into the content below.
                    top: Targets.min - Space.x3 - eyebrowHeight / 2 - linkHeight / 2,
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    widthFactor: 1,
                    child: SizedBox(
                      height: linkHeight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(link!, style: type.label.copyWith(color: t.fgDim, height: 1)),
                          const SizedBox(width: 2),
                          Icon(Icons.chevron_right_rounded, size: 18, color: t.fgMuted),
                        ],
                      ),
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
