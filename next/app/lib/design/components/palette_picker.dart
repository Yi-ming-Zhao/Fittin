/// Me → Appearance: the palettes side by side as small previews of themselves (their
/// canvas, title font, number font and swatches), and the glass opacity (1.6
/// `appearance_palette_picker.dart`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../palettes.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import '../typography.dart';
import 'pressable.dart';

class PalettePicker extends StatelessWidget {
  const PalettePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final controller = design.controller;
    final s = Strings(design.language);
    final selected = design.tokens.key;
    final options = <(String, FittinTheme, String, VoidCallback?)>[
      for (final id in FittinPaletteRegistry.ids)
        (
          id.storageKey,
          FittinPaletteRegistry.themeOf(id),
          s.t('palette_${id.storageKey}'),
          controller == null ? null : () => controller.setPalette(id.storageKey),
        ),
      for (final custom in controller?.customPalettes ?? const <CustomThemePalette>[])
        (
          custom.id,
          controller!.themeOf(custom),
          custom.name,
          () => controller.setPalette(custom.id),
        ),
    ];
    return SizedBox(
      height: 168,
      child: ListView.separated(
        key: const Key('palette-list'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.x3),
        itemBuilder: (context, i) {
          final (key, theme, name, onTap) = options[i];
          return PaletteTile(
            key: Key('palette-$key'),
            theme: theme,
            name: name,
            selected: key == selected,
            onTap: onTap,
          );
        },
      ),
    );
  }
}

/// One palette drawn in its own colours and fonts.
class PaletteTile extends StatelessWidget {
  const PaletteTile({
    super.key,
    required this.theme,
    required this.name,
    required this.selected,
    this.onTap,
    this.width = 124,
  });

  final FittinTheme theme;
  final String name;
  final bool selected;
  final VoidCallback? onTap;

  /// Null fills the width it is given (the grid of Appearance).
  final double? width;

  @override
  Widget build(BuildContext context) {
    final current = context.tokens;
    final type = FittinType.of(theme, language: context.design.language);
    final p = theme;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: name,
      excludeChildSemantics: true,
      borderRadius: BorderRadius.circular(Radii.card),
      pressedScale: 0.97,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: Motion.of(context, Motion.small),
              height: 132,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.card),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.bgDeep, p.bg, Color.lerp(p.bg, p.bgDeep, 0.48)!],
                ),
                border: Border.all(
                  color: selected ? current.accent : current.cardHairline,
                  width: selected ? 1.5 : hairline(context),
                ),
              ),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Aa', style: type.title.copyWith(fontSize: 28, height: 1, color: p.fg)),
                      const Spacer(),
                      Text(
                        '142.5',
                        style: type.numStat.copyWith(fontSize: 22, height: 1, color: p.fg),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final color in [p.accent, p.chartSeries[1], p.success, p.fgMuted])
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(color: p.bg.withValues(alpha: 0.4), width: 0.5),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 22,
                      height: 8,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.x2),
            Row(
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: current.accent),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.label.copyWith(
                      color: selected ? current.fg : current.fgDim,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
