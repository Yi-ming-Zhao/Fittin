/// What the pages of both kinds of tables share: workouts and plans.
library;

import 'package:material_ui/material_ui.dart';

import '../app/state.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'table_words.dart';

/// The text of cells that are pasted; null when the sheet was closed.
Future<String?> pasteCells(BuildContext context) => showFittinSheet<String>(
  context,
  title: TableWords(context.appRead.s).paste,
  builder: (_) => const _PasteSheet(),
);

/// Which column has [field], by its place from 0.
Future<int?> chooseColumn(
  BuildContext context, {
  required String table,
  required TableCheck check,
  required TableField field,

  /// The first row under the names.
  List<String>? sample,
}) {
  final now = check.columns.where((one) => one.field == field).firstOrNull?.column;
  return showFittinSheet<int>(
    context,
    eyebrow: table,
    title: TableWords(context.appRead.s).field(field),
    builder: (context) => SingleChildScrollView(
      child: RowGroup(
        children: [
          for (final (i, heading) in check.header.indexed)
            SettingsRow(
              key: Key('table-column-$i'),
              label: heading.trim().isEmpty ? '${i + 1}' : heading,
              sub: sample?.elementAtOrNull(i),
              trailing: now == i
                  ? Icon(Icons.check_rounded, size: 20, color: context.tokens.accent)
                  : const SizedBox.shrink(),
              onTap: () => Navigator.of(context).pop(i),
            ),
        ],
      ),
    ),
  );
}

/// What each column was taken for; a tap chooses another for it.
Future<TableField?> chooseField(
  BuildContext context, {
  required String table,
  required TableCheck check,
  required List<TableField> fields,
}) {
  final w = TableWords(context.appRead.s);
  String? heading(TableField field) {
    final at = check.columns.where((one) => one.field == field).firstOrNull?.column;
    return at == null ? null : check.header.elementAtOrNull(at);
  }

  return showFittinSheet<TableField>(
    context,
    eyebrow: table,
    title: w.columns,
    builder: (context) => SingleChildScrollView(
      child: RowGroup(
        children: [
          for (final field in fields)
            SettingsRow(
              key: Key('table-field-${field.runtimeType}'),
              label: w.field(field),
              value: heading(field) ?? '—',
              onTap: () => Navigator.of(context).pop(field),
            ),
        ],
      ),
    ),
  );
}

/// What the lifter would lose, before they choose it.
class WarningBox extends StatelessWidget {
  const WarningBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.inner + 2),
        border: Border.all(color: t.warning.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 20, color: t.warning),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Text(text, style: context.type.label.copyWith(color: t.fg, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class TableQuestion extends StatelessWidget {
  const TableQuestion(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x4, bottom: Space.x3),
    child: Text(text, style: context.type.body.copyWith(fontWeight: FontWeight.w500)),
  );
}

class _PasteSheet extends StatefulWidget {
  const _PasteSheet();

  @override
  State<_PasteSheet> createState() => _PasteSheetState();
}

class _PasteSheetState extends State<_PasteSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = TableWords(context.s);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(w.pasteHint, style: context.type.body.copyWith(color: context.tokens.fgDim)),
          const SizedBox(height: Space.x4),
          TextField(
            key: const Key('table-text'),
            controller: _text,
            autofocus: true,
            minLines: 5,
            maxLines: 8,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.multiline,
            style: context.type.label.copyWith(fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: Space.x5),
          ListenableBuilder(
            listenable: _text,
            builder: (context, _) => PrimaryButton(
              key: const Key('table-read'),
              label: w.read,
              onPressed: _text.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(context).pop(_text.text),
            ),
          ),
        ],
      ),
    );
  }
}
