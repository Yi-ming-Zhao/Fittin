/// The press behaviour every tappable component shares: a pressed overlay, a small scale,
/// a haptic, button semantics and a pointer cursor. Instant when animations are off.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';

enum Haptic { none, selection, light, medium }

/// Shows every [Pressable] below it as pressed: for the gallery's "pressed" samples.
class PressPreview extends InheritedWidget {
  const PressPreview({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PressPreview>() != null;

  @override
  bool updateShouldNotify(PressPreview oldWidget) => false;
}

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    this.child,
    this.builder,
    this.onTap,
    this.onLongPress,
    this.borderRadius = BorderRadius.zero,
    this.pressedScale = 0.985,
    this.overlay = true,
    this.haptic = Haptic.none,
    this.semanticLabel,
    this.selected,
    this.tooltip,
    this.button = true,
    this.excludeChildSemantics = false,
  });

  final Widget? child;

  /// Instead of [child], for content that changes while pressed.
  final Widget Function(BuildContext context, bool pressed)? builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final double pressedScale;

  /// Paints `pressedOverlay` over the child while pressed.
  final bool overlay;
  final Haptic haptic;
  final String? semanticLabel;
  final bool? selected;
  final String? tooltip;
  final bool button;
  final bool excludeChildSemantics;

  bool get enabled => onTap != null || onLongPress != null;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down && mounted) setState(() => _down = down);
  }

  void _tap() {
    switch (widget.haptic) {
      case Haptic.none:
        break;
      case Haptic.selection:
        HapticFeedback.selectionClick();
      case Haptic.light:
        HapticFeedback.lightImpact();
      case Haptic.medium:
        HapticFeedback.mediumImpact();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final duration = Motion.of(context, Motion.press);
    final pressed = (_down || PressPreview.of(context)) && widget.enabled;
    Widget child = AnimatedScale(
      scale: pressed ? widget.pressedScale : 1,
      duration: duration,
      curve: Motion.enter,
      child: AnimatedContainer(
        duration: duration,
        foregroundDecoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          color: pressed && widget.overlay
              ? t.pressedOverlay
              : t.pressedOverlay.withValues(alpha: 0),
        ),
        child: widget.builder?.call(context, pressed) ?? widget.child,
      ),
    );
    child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapDown: widget.enabled ? (_) => _set(true) : null,
      onTapUp: widget.enabled ? (_) => _set(false) : null,
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null ? null : _tap,
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              widget.onLongPress!();
            },
      child: child,
    );
    child = MouseRegion(
      cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: child,
    );
    if (widget.tooltip != null) {
      // Inside the node, so the button is named once; its semantics tooltip is still set
      // (what `find.byTooltip` looks for).
      child = Tooltip(message: widget.tooltip!, child: child);
    }
    child = Semantics(
      container: true,
      button: widget.button,
      enabled: widget.enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      onTap: widget.onTap == null ? null : _tap,
      onLongPress: widget.onLongPress,
      excludeSemantics: widget.excludeChildSemantics,
      child: child,
    );
    return child;
  }
}
