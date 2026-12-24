/// The top of a screen: eyebrow (where am I), title in the display font (what is this),
/// an optional subtitle and actions on the right (1.6 `DashboardScreenHeader`). Detail
/// screens get a round glass back button on the eyebrow's line.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import 'eyebrow.dart';
import 'glass_icon_button.dart';

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    this.eyebrow,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing = const [],
    this.back = false,
    this.onBack,
    this.bottom = Space.x6,
  });

  final String? eyebrow;
  final String title;
  final String? subtitle;

  /// Instead of [subtitle]: a live line (an elapsed time).
  final Widget? subtitleWidget;

  /// Usually [GlassIconButton]s, 4 px apart.
  final List<Widget> trailing;
  final bool back;
  final VoidCallback? onBack;

  /// The space under the header.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final type = design.type;
    final t = design.tokens;
    // Its own node: merged with the back button it would not be a heading on the web.
    final titleBlock = Semantics(
      container: true,
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: type.display, maxLines: 3, overflow: TextOverflow.ellipsis),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: Space.x2),
            Text(subtitle!, style: type.body.copyWith(color: t.fgDim)),
          ] else if (subtitleWidget != null) ...[
            const SizedBox(height: Space.x2),
            DefaultTextStyle(
              style: type.body.copyWith(color: t.fgDim, fontFeatures: type.numInline.fontFeatures),
              child: subtitleWidget!,
            ),
          ],
        ],
      ),
    );
    final actions = [
      for (var i = 0; i < trailing.length; i++) ...[
        if (i > 0) const SizedBox(width: Space.x1),
        trailing[i],
      ],
    ];
    // Back, eyebrow and actions on one 48 px line, the title under it: detail screens, and
    // root screens where title and actions do not fit on one line (1.6's compact header).
    Widget stacked({required bool withBack}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: Targets.min,
          child: Row(
            children: [
              if (withBack) ...[
                Transform.translate(
                  offset: const Offset(-2, 0),
                  child: GlassIconButton(
                    key: const Key('header-back'),
                    icon: Icons.chevron_left_rounded,
                    tooltip: Strings(design.language).t('back'),
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
                const SizedBox(width: Space.x2),
              ],
              Expanded(child: eyebrow == null ? const SizedBox() : Eyebrow(eyebrow!)),
              ...actions,
            ],
          ),
        ),
        SizedBox(height: withBack ? Space.x3 : Space.x2),
        titleBlock,
      ],
    );
    Widget beside() {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final eyebrowLine = type.eyebrow.fontSize! * type.eyebrow.height! * scale;
      final titleLine = type.display.fontSize! * type.display.height! * scale;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: Space.x2)],
                titleBlock,
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: Space.x3),
            Padding(
              // The buttons centred on the title's first line.
              padding: EdgeInsets.only(
                top:
                    ((eyebrow == null ? 0 : eyebrowLine + Space.x2) + (titleLine - Targets.min) / 2)
                        .clamp(0, 200),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: actions),
            ),
          ],
        ],
      );
    }

    final content = back
        ? stacked(withBack: true)
        : actions.isEmpty
        ? beside()
        : LayoutBuilder(
            builder: (context, box) {
              // A title never breaks because of the buttons: when both do not fit on one
              // line, the buttons go up to the eyebrow's line.
              final painter = TextPainter(
                text: TextSpan(text: title, style: type.display),
                textDirection: TextDirection.ltr,
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1,
              )..layout();
              final wide =
                  painter.width +
                  Space.x3 +
                  trailing.length * Targets.min +
                  (trailing.length - 1) * Space.x1;
              painter.dispose();
              return box.maxWidth < 320 || wide > box.maxWidth
                  ? stacked(withBack: false)
                  : beside();
            },
          );
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: content,
    );
  }
}
