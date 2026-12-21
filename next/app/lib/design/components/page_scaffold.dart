/// A screen: the canvas, the safe area, a column of at most 430 px with the side padding,
/// and room at the bottom for the tab bar of the shell (1.6 `DashboardPageScaffold`).
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'canvas.dart';

enum PageLayout { root, detail }

/// How much a root screen inside the shell leaves free at the bottom for the tab bar.
class ShellInsets extends InheritedWidget {
  const ShellInsets({super.key, required this.bottom, required super.child});

  final double bottom;

  static double bottomOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellInsets>()?.bottom ?? 0;

  @override
  bool updateShouldNotify(ShellInsets oldWidget) => oldWidget.bottom != bottom;
}

class PageScaffold extends StatelessWidget {
  /// A scrolling column of [children].
  const PageScaffold({
    super.key,
    this.layout = PageLayout.root,
    required List<Widget> this.children,
    this.bottomBar,
    this.controller,
  }) : body = null;

  /// [body] fills the column as it is (it scrolls by itself, or does not scroll).
  const PageScaffold.body({
    super.key,
    this.layout = PageLayout.root,
    required Widget this.body,
    this.bottomBar,
  }) : children = null,
       controller = null;

  final PageLayout layout;
  final List<Widget>? children;
  final Widget? body;

  /// Pinned at the bottom above the safe area (e.g. a glass bar with the main button).
  final Widget? bottomBar;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = Space.side(width);
    final shell = ShellInsets.bottomOf(context);
    final top = layout == PageLayout.root ? Space.x6 : Space.x5;
    Widget content;
    if (children != null) {
      content = ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          side,
          top,
          side,
          Space.x6 + (bottomBar == null ? shell : 0),
        ),
        children: children!,
      );
    } else {
      content = body!;
    }
    return Material(
      type: MaterialType.transparency,
      child: FittinCanvas(
        child: SafeArea(
          bottom: bottomBar == null && shell == 0,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Space.column + 40),
                    child: content,
                  ),
                ),
              ),
              if (bottomBar != null)
                Padding(
                  padding: EdgeInsets.only(bottom: shell),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: Space.column + 40),
                      child: bottomBar,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
