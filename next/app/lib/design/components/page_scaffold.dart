/// A screen: the canvas, the safe area, a column of at most 430 px with the side padding,
/// and room at the bottom for the tab bar of the shell (1.6 `DashboardPageScaffold`). A main
/// page is [PageScaffold.wide]: on a wide screen its [TwoColumns] stand next to each other.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';
import 'canvas.dart';
import 'two_columns.dart';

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
    this.wide = false,
  }) : body = null;

  /// [body] fills the column as it is (it scrolls by itself, or does not scroll).
  const PageScaffold.body({
    super.key,
    this.layout = PageLayout.root,
    required Widget this.body,
    this.bottomBar,
  }) : children = null,
       controller = null,
       wide = false;

  final PageLayout layout;
  final List<Widget>? children;
  final Widget? body;

  /// Pinned at the bottom above the safe area (e.g. a glass bar with the main button).
  final Widget? bottomBar;
  final ScrollController? controller;

  /// It has [TwoColumns] and is as wide as both of them where there is room.
  final bool wide;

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
        padding: EdgeInsets.fromLTRB(side, top, side, Space.x6 + (bottomBar == null ? shell : 0)),
        // On a phone the columns are part of the list, which builds only what is seen.
        children: [
          for (final child in children!)
            if (child is TwoColumns && !TwoColumns.of(context)) ...[
              ...child.left,
              ...child.right,
            ] else
              child,
        ],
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
                child: Stack(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth:
                              (wide && TwoColumns.of(context) ? TwoColumns.widest : Space.column) +
                              40,
                        ),
                        child: content,
                      ),
                    ),
                    if (children != null && bottomBar != null) const PageFade(),
                  ],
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

/// Buttons or keys pinned at the bottom of a page: with the margins of its list, and a little
/// air under them. What is glass from edge to edge does without.
class PageBottom extends StatelessWidget {
  const PageBottom({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return Padding(padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3), child: child);
  }
}

/// The list fades out over a pinned bar instead of being cut off.
class PageFade extends StatelessWidget {
  const PageFade({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ground = Color.lerp(t.bg, t.bgDeep, 0.4)!;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: Space.x6,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [ground.withValues(alpha: 0), ground],
            ),
          ),
        ),
      ),
    );
  }
}
