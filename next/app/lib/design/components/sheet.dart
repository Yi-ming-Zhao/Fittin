/// A sheet from the bottom: glass with 28 px top corners, a grab handle, a title in the
/// title size and a close button, at most 90% of the screen tall.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import 'eyebrow.dart';
import 'glass.dart';
import 'glass_icon_button.dart';

/// Shows [builder]'s content in a [SheetFrame]. [tall] makes it 86% of the screen
/// whatever its content (lists that scroll).
Future<T?> showFittinSheet<T>(
  BuildContext context, {
  required String title,
  String? eyebrow,
  required WidgetBuilder builder,
  bool tall = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (context) => SheetFrame(
      title: title,
      eyebrow: eyebrow,
      tall: tall,
      child: Builder(builder: builder),
    ),
  );
}

class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    this.eyebrow,
    required this.child,
    this.tall = false,
    this.onClose,
  });

  final String title;
  final String? eyebrow;
  final Widget child;
  final bool tall;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final type = design.type;
    final t = design.tokens;
    final media = MediaQuery.of(context);
    final side = Space.side(media.size.width);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Center(
          child: Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: t.fgFaint.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(side, Space.x3, side - 6, Space.x3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 6)],
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: type.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x2),
              GlassIconButton(
                icon: Icons.close_rounded,
                tooltip: Strings(design.language).t('close'),
                onPressed: onClose ?? () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
        Flexible(
          child: Padding(
            padding: EdgeInsets.fromLTRB(side, 0, side, Space.x4 + media.padding.bottom),
            child: child,
          ),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
        child: SizedBox(
          height: tall ? media.size.height * 0.86 : null,
          child: GlassSurface(
            // Solid: the dimmed page behind would turn a light sheet grey.
            frosted: false,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
            child: body,
          ),
        ),
      ),
    );
  }
}
