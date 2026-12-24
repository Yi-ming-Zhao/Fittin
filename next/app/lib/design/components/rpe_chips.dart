/// How hard the set was: RPE 6 to 10 in half steps, in a 5 × 2 grid with a "?" for what
/// RPE means (or, with [RpeChips.onMore], a "…" that opens every value from 1 to 10, so
/// 1.6's whole range stays possible). Nothing is chosen at first; tapping the chosen one
/// clears it. The line above says what the chosen RPE means in reps left.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import 'eyebrow.dart';
import 'pressable.dart';

const rpeValues = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];

String rpeText(double rpe) => rpe == rpe.roundToDouble() ? '${rpe.round()}' : '$rpe';

class RpeChips extends StatelessWidget {
  const RpeChips({
    super.key,
    required this.value,
    required this.onChanged,
    this.onHelp,
    this.onMore,
    this.header = true,
    this.cellHeight = Targets.min,
  });

  final double? value;
  final ValueChanged<double?>? onChanged;
  final VoidCallback? onHelp;

  /// When given, the tenth cell is "…" (or a chosen value outside 6–10) and opens the
  /// whole scale instead of the explainer.
  final VoidCallback? onMore;
  final bool header;

  /// The height of a cell's touch area: 48, or 56 in the session.
  final double cellHeight;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    const gap = 2.0;
    final grid = LayoutBuilder(
      builder: (context, box) {
        final cell = ((box.maxWidth - gap * 4) / 5).floorToDouble();
        Widget sized(Widget child) => SizedBox(width: cell, height: cellHeight, child: child);
        final outside = value != null && !rpeValues.contains(value);
        final pill = cellHeight > Targets.min ? 42.0 : 36.0;
        return Wrap(
          spacing: gap,
          runSpacing: 0,
          children: [
            for (final rpe in rpeValues)
              sized(
                _RpeCell(
                  label: rpeText(rpe),
                  selected: value == rpe,
                  pill: pill,
                  onTap: onChanged == null ? null : () => onChanged!(value == rpe ? null : rpe),
                ),
              ),
            if (onMore != null)
              sized(
                _RpeCell(
                  label: outside ? rpeText(value!) : '…',
                  selected: outside,
                  pill: pill,
                  semantic: outside ? null : s.t('rpeAll'),
                  onTap: onChanged == null ? null : onMore,
                ),
              )
            else
              sized(
                Pressable(
                  onTap: onHelp,
                  overlay: false,
                  pressedScale: 0.94,
                  tooltip: s.t('rpeWhat'),
                  semanticLabel: s.t('rpeWhat'),
                  excludeChildSemantics: true,
                  child: Center(
                    child: Icon(Icons.help_outline_rounded, size: 20, color: t.fgMuted),
                  ),
                ),
              ),
          ],
        );
      },
    );
    if (!header) return grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Eyebrow('RPE'),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Text(
                value == null
                    ? s.t('rpeNone')
                    : rpeValues.contains(value)
                    ? s.t('rpe${rpeText(value!).replaceAll('.', '_')}')
                    : s.t('rpeLow'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: type.label.copyWith(color: value == null ? t.fgFaint : t.fgDim),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.x1),
        grid,
      ],
    );
  }
}

class _RpeCell extends StatelessWidget {
  const _RpeCell({
    required this.label,
    required this.selected,
    required this.pill,
    this.onTap,
    this.semantic,
  });

  final String label;
  final bool selected;

  /// The height of the visible pill inside the cell.
  final double pill;
  final VoidCallback? onTap;
  final String? semantic;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = onTap == null
        ? t.fgFaint
        : selected
        ? t.accent
        : t.fgDim;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.94,
      selected: selected,
      semanticLabel: semantic ?? 'RPE $label',
      excludeChildSemantics: true,
      child: Center(
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.small),
          curve: Motion.enter,
          height: pill,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? t.accentDim : t.accentDim.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: selected ? t.accent.withValues(alpha: 0.45) : t.border,
              width: hairline(context),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: context.type.numberAt(
              15,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}
