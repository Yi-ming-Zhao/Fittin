/// A short message in a glass pill above the tab bar, for 3 s, with an optional action
/// (Undo, Try again). Replaces Material snack bars: [ToastController.show] from anywhere,
/// [ToastHost] above the navigator shows it.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'glass.dart';
import 'tab_bar.dart';
import 'text_action.dart';

@immutable
class ToastMessage {
  const ToastMessage(
    this.text, {
    this.action,
    this.onAction,
    this.duration = const Duration(seconds: 3),
  });

  final String text;
  final String? action;
  final VoidCallback? onAction;
  final Duration duration;
}

class ToastController extends ChangeNotifier {
  ToastMessage? _current;
  int _serial = 0;

  /// Shown under the top bar instead of above the tab bar: for the session, whose buttons
  /// between two sets are at the bottom and must never be covered.
  bool atTop = false;

  ToastMessage? get current => _current;
  int get serial => _serial;

  void show(ToastMessage message) {
    _current = message;
    _serial++;
    notifyListeners();
  }

  void hide() {
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }
}

/// Hides the toast when a sheet or dialog opens: it would sit over the sheet's buttons
/// (a Material snack bar was covered by the sheet instead).
class ToastRouteObserver extends NavigatorObserver {
  ToastRouteObserver(this.controller);

  final ToastController controller;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) controller.hide();
  }
}

/// Shows the controller's toast over [child]. The timer lives here, so it ends with the
/// widget.
class ToastHost extends StatefulWidget {
  const ToastHost({super.key, required this.controller, required this.child});

  final ToastController controller;
  final Widget child;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> {
  Timer? _timer;
  int _shown = -1;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(ToastHost old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  void _changed() {
    final message = widget.controller.current;
    if (message != null && widget.controller.serial != _shown) {
      _shown = widget.controller.serial;
      _timer?.cancel();
      _timer = Timer(message.duration, widget.controller.hide);
    }
    if (message == null) _timer?.cancel();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.controller.current;
    final atTop = widget.controller.atTop;
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: Space.x4,
          right: Space.x4,
          top: atTop ? padding.top + 60 : null,
          bottom: atTop ? null : padding.bottom + FittinTabBar.reserved,
          child: Center(
            child: AnimatedSwitcher(
              duration: Motion.of(context, Motion.small),
              switchInCurve: Motion.enter,
              switchOutCurve: Motion.leave,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: Offset(0, atTop ? -0.4 : 0.4),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: message == null
                  ? const SizedBox.shrink()
                  // A toast that only says something lets taps through to what is under it.
                  : IgnorePointer(
                      key: ValueKey(widget.controller.serial),
                      ignoring: message.onAction == null,
                      child: Toast(
                        message: message,
                        onAction: message.onAction == null
                            ? null
                            : () {
                                widget.controller.hide();
                                message.onAction!();
                              },
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class Toast extends StatelessWidget {
  const Toast({super.key, required this.message, this.onAction});

  final ToastMessage message;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final t = context.tokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 398, minHeight: 52),
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          liveRegion: true,
          child: GlassSurface(
            floating: true,
            borderRadius: BorderRadius.circular(26),
            padding: EdgeInsets.fromLTRB(
              Space.x5,
              2,
              message.action == null ? Space.x5 : Space.x1,
              2,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.x3),
                      child: Text(message.text, style: type.body.copyWith(color: t.fg)),
                    ),
                  ),
                  if (message.action != null) ...[
                    const SizedBox(width: Space.x2),
                    TextAction(label: message.action!, onPressed: onAction, accent: true),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
