/// The sets of an exercise as a rail: one segment per set, 6 px tall and 3 px apart,
/// coloured by state; the current set is 10 px tall with a 2 px ring. Tap a segment to go
/// to its set; hold it to see what was done ("102.5 × 5 @8").
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';

enum RailState { done, skipped, failed, current, upcoming }

@immutable
class RailSet {
  const RailSet(this.state, {this.label, this.warmup = false});

  final RailState state;

  /// What it shows when held: "102.5 × 5 @8", or the aim.
  final String? label;

  /// A warm-up: a narrower segment.
  final bool warmup;
}

class SetRail extends StatelessWidget {
  const SetRail({super.key, required this.sets, this.onSelect, this.semanticsLabel});

  final List<RailSet> sets;
  final ValueChanged<int>? onSelect;

  /// "Set 4 of 6", for screen readers.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final current = sets.indexWhere((set) => set.state == RailState.current);
    final duration = Motion.of(context, Motion.small);
    Color fill(RailSet set) => switch (set.state) {
      RailState.done => t.setCompleted,
      RailState.skipped => t.setSkipped.withValues(alpha: 0.75),
      RailState.failed => t.danger,
      RailState.current => t.accentDim,
      RailState.upcoming => t.setUpcoming.withValues(alpha: set.warmup ? 0.22 : 0.34),
    };
    return Semantics(
      label: semanticsLabel,
      onIncrease: onSelect != null && current >= 0 && current < sets.length - 1
          ? () => onSelect!(current + 1)
          : null,
      onDecrease: onSelect != null && current > 0 ? () => onSelect!(current - 1) : null,
      child: SizedBox(
        height: Targets.min,
        child: Row(
          children: [
            for (var i = 0; i < sets.length; i++) ...[
              if (i > 0) const SizedBox(width: 3),
              Expanded(
                flex: sets[i].warmup ? 6 : 10,
                child: Tooltip(
                  message: sets[i].label ?? '',
                  triggerMode: sets[i].label == null
                      ? TooltipTriggerMode.manual
                      : TooltipTriggerMode.longPress,
                  excludeFromSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: onSelect == null ? null : () => onSelect!(i),
                    child: Center(
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Motion.enter,
                        height: sets[i].state == RailState.current ? 10 : 6,
                        decoration: BoxDecoration(
                          color: fill(sets[i]),
                          borderRadius: BorderRadius.circular(Radii.pill),
                          border: sets[i].state == RailState.current
                              ? Border.all(color: t.setCurrent, width: 2)
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
