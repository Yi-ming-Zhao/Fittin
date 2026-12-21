/// Two to four choices in a hairline pill; the chosen one is an `accentDim` thumb that
/// slides (1.6 `FittinSegmented`). 40 px to see, 48 px to touch; segments share the width.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'pressable.dart';

class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.expand = true,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;

  /// Fills the width it is given; otherwise as wide as its longest label needs.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final index = options.indexWhere((option) => option.$1 == value);
    final style = type.label.copyWith(fontWeight: FontWeight.w600, height: 1.2);
    final scaler = MediaQuery.textScalerOf(context);
    double widest = 0;
    for (final (_, label) in options) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    final natural = (widest + 32).clamp(64.0, 400.0) * options.length + 8;
    return LayoutBuilder(
      builder: (context, box) {
        final width = expand || natural > box.maxWidth
            ? (box.maxWidth.isFinite ? box.maxWidth : natural)
            : natural;
        final segment = (width - 8) / options.length;
        final duration = Motion.of(context, Motion.small);
        return SizedBox(
          width: width,
          height: Targets.min,
          child: Stack(
            children: [
              // The track: a hairline pill, 40 px, centred in the 48 px touch row.
              Positioned(
                left: 0,
                right: 0,
                top: 4,
                bottom: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(color: t.border, width: hairline(context)),
                  ),
                ),
              ),
              if (index >= 0)
                AnimatedPositioned(
                  duration: duration,
                  curve: Motion.enter,
                  left: 4 + segment * index,
                  width: segment,
                  top: 8,
                  bottom: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.accentDim,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(
                        color: t.accent.withValues(alpha: 0.35),
                        width: hairline(context),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                left: 4,
                right: 4,
                child: Row(
                  children: [
                    for (final (option, label) in options)
                      Expanded(
                        child: Pressable(
                          onTap: onChanged == null || option == value
                              ? (onChanged == null ? null : () {})
                              : () => onChanged!(option),
                          haptic: Haptic.selection,
                          overlay: false,
                          pressedScale: 0.97,
                          selected: option == value,
                          semanticLabel: label,
                          excludeChildSemantics: true,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: AnimatedDefaultTextStyle(
                                duration: duration,
                                style: style.copyWith(
                                  color: onChanged == null
                                      ? t.fgFaint
                                      : option == value
                                      ? t.accent
                                      : t.fgDim,
                                ),
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
