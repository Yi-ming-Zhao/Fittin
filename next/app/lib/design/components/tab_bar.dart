/// The six tabs (1.6 `glass_bottom_nav.dart`): a floating glass pill, 64 px tall, at
/// most 398 wide, 12 px above the safe area. The active tab is an accent capsule that
/// slides; inactive labels are hidden on screens under 400 px wide.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'glass.dart';
import 'pressable.dart';

@immutable
class TabItem {
  const TabItem({required this.id, required this.label, required this.icon});

  final String id;
  final String label;
  final IconData icon;
}

class FittinTabBar extends StatelessWidget {
  const FittinTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });

  static const height = 64.0;
  static const gap = 12.0;

  /// What a screen above the tab bar leaves free at the bottom (without the safe area).
  static const reserved = height + gap + Space.x3;

  final List<TabItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final screen = MediaQuery.sizeOf(context).width;
    final showAll = screen >= 400;
    final duration = Motion.of(context, Motion.card);
    return SafeArea(
      top: false,
      bottom: false,
      // 12 at the sides below 360 px, so each of the six tabs is still 48 wide at 320.
      minimum: EdgeInsets.fromLTRB(
        screen < 360 ? Space.x3 : Space.x4,
        0,
        screen < 360 ? Space.x3 : Space.x4,
        gap + MediaQuery.paddingOf(context).bottom,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 398),
          child: SizedBox(
            height: height,
            child: GlassSurface(
              floating: true,
              borderRadius: BorderRadius.circular(Radii.pill),
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = (box.maxWidth - 8) / items.length;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: duration,
                        curve: Motion.enter,
                        left: 4 + width * index + 2,
                        width: width - 4,
                        top: 6,
                        bottom: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: t.accent,
                            borderRadius: BorderRadius.circular(Radii.pill),
                            boxShadow: [
                              BoxShadow(
                                color: t.accent.withValues(alpha: 0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned.fill(
                        left: 4,
                        right: 4,
                        child: Row(
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Expanded(
                                child: _Tab(
                                  key: Key('tab-${items[i].id}'),
                                  item: items[i],
                                  active: i == index,
                                  showLabel: i == index || showAll,
                                  onTap: () => onChanged(i),
                                  // As in 1.6: small capitals in English, a little open.
                                  upper: !type.zh,
                                  textStyle: type.label.copyWith(
                                    fontSize: type.zh ? 11 : 10,
                                    letterSpacing: type.zh ? 0 : 0.4,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.item,
    required this.active,
    required this.showLabel,
    required this.onTap,
    required this.textStyle,
    required this.upper,
  });

  final TabItem item;
  final bool active;
  final bool showLabel;
  final VoidCallback onTap;
  final TextStyle textStyle;
  final bool upper;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final duration = Motion.of(context, Motion.small);
    final color = active ? t.accentInk : t.fgDim;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.92,
      selected: active,
      semanticLabel: item.label,
      excludeChildSemantics: true,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: duration,
              child: Icon(
                item.icon,
                key: ValueKey(active),
                size: showLabel ? 20 : 22,
                color: color,
              ),
            ),
            if (showLabel) ...[
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                // Large text shrinks to the tab rather than being cut.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    upper ? item.label.toUpperCase() : item.label,
                    maxLines: 1,
                    softWrap: false,
                    style: textStyle.copyWith(
                      color: active ? t.accentInk : t.fgMuted,
                      fontWeight: FontWeight.w600,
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
