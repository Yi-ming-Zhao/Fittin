/// The text of an answer: what the core made of the model's Markdown, in the type of the
/// app. Long-press selects it; a link shows where it goes before it opens.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_strings.dart';

class ChatText extends StatelessWidget {
  const ChatText({super.key, required this.blocks, this.writing = false});

  final List<TextBlock> blocks;

  /// More comes: a mark stands behind the last word.
  final bool writing;

  @override
  Widget build(BuildContext context) => SelectionArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, block) in blocks.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : _gap(blocks[i - 1], block)),
            child: _Block(block: block, last: writing && i == blocks.length - 1),
          ),
      ],
    ),
  );

  static double _gap(TextBlock before, TextBlock block) {
    bool listed(TextBlock block) => block.kind is TextKindItem || block.kind is TextKindMore;
    if (listed(before) && listed(block)) return 6;
    if (block.kind is TextKindHeading) return Space.x5;
    if (before.kind is TextKindHeading) return Space.x2;
    return Space.x3;
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.block, required this.last});

  final TextBlock block;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final body = type.body.copyWith(height: 1.5, fontFeatures: tabular);
    final Widget child = switch (block.kind) {
      TextKindHeading(:final level) => Semantics(
        header: true,
        child: SpanText(
          block.spans,
          style: level == 1 ? type.heading.copyWith(fontSize: 19, height: 1.3) : type.heading,
          caret: last,
        ),
      ),
      TextKindItem(:final depth, :final number) => _Listed(
        depth: depth,
        mark: number == null ? null : '$number.',
        child: SpanText(block.spans, style: body, caret: last),
      ),
      TextKindMore(:final depth) => _Listed(
        depth: depth,
        bare: true,
        child: SpanText(block.spans, style: body, caret: last),
      ),
      TextKindCode() => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
        decoration: BoxDecoration(
          color: t.inkFill,
          borderRadius: BorderRadius.circular(Radii.inner),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SpanText(block.spans, style: body.copyWith(fontSize: 14)),
        ),
      ),
      TextKindRule() => Container(height: hairline(context), color: t.borderSubtle),
      TextKindTable(:final rows) => _Table(rows: rows),
      _ => SpanText(block.spans, style: body, caret: last),
    };
    if (!block.quoted) return child;
    return Container(
      padding: const EdgeInsets.only(left: Space.x3),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: t.borderHi, width: 2)),
      ),
      child: child,
    );
  }
}

class _Listed extends StatelessWidget {
  const _Listed({required this.depth, this.mark, this.bare = false, required this.child});

  final int depth;

  /// The number of the entry, or null for a dot.
  final String? mark;
  final bool bare;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final scale = MediaQuery.textScalerOf(context);
    return Padding(
      padding: EdgeInsets.only(left: depth * Space.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: scale.scale(mark == null ? 16 : 24),
            child: bare
                ? null
                : mark != null
                ? Text(
                    mark!,
                    style: type.body.copyWith(height: 1.5, color: t.fgMuted, fontFeatures: tabular),
                  )
                : Padding(
                    padding: EdgeInsets.only(top: scale.scale(9), left: 1),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                      ),
                    ),
                  ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// A table as History writes them: hairlines between the rows, no box. Wider than the
/// screen, it scrolls by itself.
class _Table extends StatelessWidget {
  const _Table({required this.rows});

  final List<TextRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final columns = rows.fold(0, (most, row) => row.cells.length > most ? row.cells.length : most);
    if (columns == 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              for (final (i, row) in rows.indexed)
                TableRow(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: i == rows.length - 1 ? const Color(0x00000000) : t.borderSubtle,
                        width: hairline(context),
                      ),
                    ),
                  ),
                  children: [
                    for (var c = 0; c < columns; c++)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          0,
                          i == 0 ? 0 : 9,
                          c == columns - 1 ? 0 : Space.x4,
                          i == 0 ? Space.x2 : 9,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: SpanText(
                            c < row.cells.length ? row.cells[c].spans : const [],
                            style: i == 0
                                ? type.eyebrow.copyWith(color: t.fgMuted, letterSpacing: 0.2)
                                : type.label.copyWith(
                                    fontSize: 14,
                                    color: c == 0 ? t.fgDim : t.fg,
                                    fontFeatures: tabular,
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spans on lines. It owns what listens to taps on links.
class SpanText extends StatefulWidget {
  const SpanText(this.spans, {super.key, required this.style, this.caret = false});

  final List<ChatSpan> spans;
  final TextStyle style;
  final bool caret;

  @override
  State<SpanText> createState() => _SpanTextState();
}

class _SpanTextState extends State<SpanText> {
  final _taps = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  void _forget() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  TapGestureRecognizer _opens(String link) {
    final tap = TapGestureRecognizer()..onTap = () => _open(link);
    _taps.add(tap);
    return tap;
  }

  /// The words of a link come from the model and can say anything, so the address is shown.
  Future<void> _open(String link) async {
    final app = context.appRead;
    final w = AgentStrings(app.s);
    final open = await showFittinDialog<bool>(
      context,
      title: w.openLink,
      body: link,
      actions: [DialogAction(w.openInBrowser, true), DialogAction(w.copyLink, false)],
    );
    if (open == null) return;
    final address = Uri.tryParse(link);
    if (open && address != null) return app.device.openUrl(address);
    await Clipboard.setData(ClipboardData(text: link));
    app.say(w.linkCopied);
  }

  @override
  Widget build(BuildContext context) {
    _forget();
    final t = context.tokens;
    TextStyle style(ChatSpan span) => TextStyle(
      fontWeight: span.bold ? FontWeight.w600 : null,
      fontStyle: span.italic ? FontStyle.italic : null,
      color: span.link != null ? t.accent : null,
      backgroundColor: span.code ? t.inkFill : null,
      decoration: TextDecoration.combine([
        if (span.struck) TextDecoration.lineThrough,
        if (span.link != null) TextDecoration.underline,
      ]),
      decorationColor: t.accent.withValues(alpha: 0.5),
    );
    return Text.rich(
      TextSpan(
        children: [
          for (final span in widget.spans)
            TextSpan(
              text: span.text,
              style: style(span),
              recognizer: span.link == null ? null : _opens(span.link!),
            ),
          if (widget.caret)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                margin: const EdgeInsets.only(left: 4),
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
      style: widget.style,
    );
  }
}
