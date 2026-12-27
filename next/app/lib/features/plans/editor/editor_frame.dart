/// The frame every page of the plan editor shares: one level of the plan, the way back up
/// at the top, what is wrong here, and room for keys at the bottom.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/state.dart';
import '../../../design/design.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'plan_editor.dart';

/// A level above this page. A tap goes there.
class Crumb {
  const Crumb(this.label, this.onTap, {this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;
}

/// One level of the plan as a page. [slivers] scroll; [dock] stands still under them.
class EditorPage extends StatelessWidget {
  const EditorPage({
    super.key,
    this.crumbs = const [],
    this.eyebrow,
    this.menu,
    this.editor,
    required this.slivers,
    this.dock,
    this.controller,
  });

  final List<Crumb> crumbs;

  /// In place of the crumbs, on the first page.
  final String? eyebrow;

  /// What the ⋯ button opens.
  final VoidCallback? menu;

  /// With it the page has a button that takes the last change back.
  final PlanEditor? editor;
  final List<Widget> slivers;
  final Widget? dock;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    // The page is no Scaffold: it makes room for the keyboard of the phone itself.
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                key: const Key('editor-page'),
                controller: controller,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(side, Space.x5, side, 0),
                    sliver: SliverToBoxAdapter(
                      child: SizedBox(
                        height: Targets.min,
                        child: Row(
                          children: [
                            Transform.translate(
                              offset: const Offset(-2, 0),
                              child: GlassIconButton(
                                key: const Key('header-back'),
                                icon: Icons.chevron_left_rounded,
                                tooltip: s.t('back'),
                                onPressed: () => Navigator.of(context).maybePop(),
                              ),
                            ),
                            const SizedBox(width: Space.x1),
                            Expanded(
                              child: eyebrow != null
                                  ? Padding(
                                      padding: const EdgeInsets.only(left: Space.x1),
                                      child: Eyebrow(eyebrow!),
                                    )
                                  : _Path(crumbs),
                            ),
                            if (editor case final editor? when editor.canUndo)
                              GlassIconButton(
                                key: const Key('editor-undo'),
                                icon: Icons.undo_rounded,
                                tooltip: s.es('undo'),
                                onPressed: () {
                                  editor.undo();
                                  editor.app.say(
                                    s.es('undone'),
                                    action: s.es('redo'),
                                    onAction: editor.redo,
                                  );
                                },
                              ),
                            if (editor != null && editor!.canUndo && menu != null)
                              const SizedBox(width: Space.x2),
                            if (menu != null)
                              GlassIconButton(
                                key: const Key('editor-menu'),
                                icon: Icons.more_horiz_rounded,
                                tooltip: s.es('more'),
                                onPressed: menu,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  for (final sliver in slivers)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: side),
                      sliver: sliver,
                    ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: dock == null
                          ? Space.x10 + MediaQuery.paddingOf(context).bottom
                          : Space.x6,
                    ),
                  ),
                ],
              ),
            ),
            ?dock,
          ],
        ),
      ),
    );
  }
}

/// A box among the slivers of a page.
Widget inPage(Widget child) => SliverToBoxAdapter(child: child);

/// The way up: every level above this one, each a tap away.
class _Path extends StatelessWidget {
  const _Path(this.crumbs);

  final List<Crumb> crumbs;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.type.label.copyWith(color: t.fgDim);
    return Row(
      children: [
        for (final (i, crumb) in crumbs.indexed) ...[
          if (i > 0) Icon(Icons.chevron_right_rounded, size: 16, color: t.fgFaint),
          Flexible(
            flex: crumb.icon != null ? 0 : 1,
            child: Pressable(
              key: Key('crumb-$i'),
              onTap: crumb.onTap,
              overlay: false,
              semanticLabel: crumb.label,
              tooltip: crumb.icon == null ? null : crumb.label,
              excludeChildSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Targets.min, minWidth: Targets.min),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: crumb.icon != null
                      ? Icon(crumb.icon, size: 20, color: t.fgDim)
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Space.x1),
                          child: Text(
                            crumb.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A name that is changed where it stands, in the size of a title.
class NameField extends StatefulWidget {
  const NameField({
    super.key,
    required this.text,
    required this.hint,
    required this.onChanged,
    this.wrong = false,
  });

  final String text;
  final String hint;
  final ValueChanged<String> onChanged;

  /// It is missing.
  final bool wrong;

  @override
  State<NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<NameField> {
  late final _text = TextEditingController(text: widget.text);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(NameField old) {
    super.didUpdateWidget(old);
    // Changed from outside: undone, or read again.
    if (widget.text != _text.text) _text.text = widget.text;
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.type.display;
    final line = _focus.hasFocus
        ? t.accent
        : widget.wrong
        ? t.warning
        : t.accent.withValues(alpha: 0);
    const none = InputBorder.none;
    return Container(
      constraints: const BoxConstraints(minHeight: Targets.min),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: line, width: 1.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              focusNode: _focus,
              style: style,
              cursorColor: t.accent,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              onChanged: widget.onChanged,
              onSubmitted: (_) => _focus.unfocus(),
              onTapOutside: (_) => _focus.unfocus(),
              decoration: InputDecoration(
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 5),
                hintText: widget.hint,
                hintMaxLines: 2,
                hintStyle: style.copyWith(color: t.fgFaint),
                border: none,
                enabledBorder: none,
                focusedBorder: none,
              ),
            ),
          ),
          if (!_focus.hasFocus)
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.only(top: 15, left: Space.x2),
                child: Icon(Icons.edit_rounded, size: 18, color: t.fgFaint),
              ),
            ),
        ],
      ),
    );
  }
}

/// A quiet line that says what has to be fixed here. A tap goes there.
class ProblemLine extends StatelessWidget {
  const ProblemLine({super.key, required this.problems, required this.onTap});

  final List<PlanProblem> problems;
  final ValueChanged<PlanProblem> onTap;

  @override
  Widget build(BuildContext context) {
    if (problems.isEmpty) return const SizedBox.shrink();
    final s = context.s;
    final t = context.tokens;
    final one = problems.length == 1;
    final text = one ? faultText(s, problems.first.fault) : s.en('toFix', problems.length);
    return Pressable(
      key: const Key('problem-line'),
      onTap: () => onTap(problems.first),
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      semanticLabel: text,
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, size: 20, color: t.warning),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Text(text, style: context.type.label.copyWith(color: t.fg)),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: t.fgMuted),
          ],
        ),
      ),
    );
  }
}

/// The grip of a card in a list: drag it to move the card, tap it for what else can be done
/// with it. One button in place of four.
class CardGrip extends StatelessWidget {
  const CardGrip({super.key, required this.index, required this.label, required this.onTap});

  final int index;

  /// What it is the grip of, for screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    child: Pressable(
      onTap: onTap,
      overlay: false,
      haptic: Haptic.selection,
      semanticLabel: context.s.es('optionsOf', {'name': label}),
      excludeChildSemantics: true,
      child: SizedBox.square(
        dimension: Targets.min,
        child: Icon(Icons.drag_indicator_rounded, size: 22, color: context.tokens.fgMuted),
      ),
    ),
  );
}

/// Cards that can be dragged by their [CardGrip]. The dragged one lifts off the page.
class DragList extends StatelessWidget {
  const DragList({
    super.key,
    required this.count,
    required this.itemKey,
    required this.builder,
    required this.onMove,
  });

  final int count;
  final Key Function(int index) itemKey;
  final IndexedWidgetBuilder builder;
  final void Function(int from, int to) onMove;

  @override
  Widget build(BuildContext context) => SliverReorderableList(
    itemCount: count,
    itemBuilder: (context, i) => KeyedSubtree(key: itemKey(i), child: builder(context, i)),
    onReorderItem: onMove,
    proxyDecorator: (child, index, animation) => AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = context.tokens;
        final up = Curves.easeOut.transform(animation.value);
        return Material(
          type: MaterialType.transparency,
          child: Transform.scale(
            scale: 1 + 0.02 * up,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.surfaceSolid.withValues(alpha: up),
                borderRadius: BorderRadius.circular(Radii.card),
                boxShadow: [
                  BoxShadow(color: t.shadowStrong, blurRadius: 24 * up, offset: Offset(0, 8 * up)),
                ],
              ),
              child: child,
            ),
          ),
        );
      },
      child: child,
    ),
  );
}

/// A sheet of rows, each doing one thing and closing the sheet.
Future<void> showRows(
  BuildContext context, {
  required String title,
  String? eyebrow,
  required List<RowOf> rows,
}) async {
  final chosen = await showFittinSheet<VoidCallback>(
    context,
    title: title,
    eyebrow: eyebrow,
    builder: (context) => SingleChildScrollView(
      child: RowGroup(
        children: [
          for (final row in rows)
            SettingsRow(
              key: row.key,
              icon: row.icon,
              label: row.label,
              sub: row.sub,
              danger: row.danger,
              chevron: row.more,
              onTap: () => Navigator.of(context).pop(row.onTap),
            ),
        ],
      ),
    ),
  );
  chosen?.call();
}

class RowOf {
  const RowOf(
    this.icon,
    this.label,
    this.onTap, {
    this.key,
    this.sub,
    this.danger = false,
    this.more = false,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final String? sub;
  final VoidCallback onTap;
  final bool danger;

  /// It opens something else.
  final bool more;
}

/// A longer text in a sheet: the plan's description, a note. Null when it was closed.
Future<String?> showTextSheet(
  BuildContext context, {
  required String title,
  required String eyebrow,
  required String text,
  required String hint,
}) => showFittinSheet<String>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (_) => _TextSheet(text: text, hint: hint),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({required this.text, required this.hint});

  final String text;
  final String hint;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Flexible(
        child: TextField(
          key: const Key('text-field'),
          controller: _text,
          autofocus: true,
          minLines: 3,
          maxLines: 10,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          style: context.type.body,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          decoration: InputDecoration(hintText: widget.hint),
        ),
      ),
      const SizedBox(height: Space.x4),
      PrimaryButton(
        key: const Key('text-done'),
        label: context.s.es('done'),
        onPressed: () => Navigator.of(context).pop(_text.text.trim()),
      ),
    ],
  );
}

/// The add button at the end of a list of cards: as wide as they are, and quiet.
class AddCard extends StatelessWidget {
  const AddCard({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.card),
      semanticLabel: label,
      excludeChildSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          color: t.fg.withValues(alpha: t.isDark ? 0.045 : 0.035),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 20, color: t.accent),
            const SizedBox(width: Space.x2),
            Flexible(
              child: Text(
                label,
                style: context.type.label.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: t.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
