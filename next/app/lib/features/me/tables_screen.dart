/// Old workouts from tables: the files, what the core could not know, and what would be
/// added. Nothing is saved before the button is pressed.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/workout_row.dart';
import 'backups_screen.dart';
import 'me_strings.dart';
import 'me_widgets.dart';
import 'table_files.dart';
import 'table_strings.dart';

/// A file or what was pasted. Its sheets are written the same way, so a question about it is
/// asked once.
class _Source {
  _Source(this.name, this.sheets) : columns = [for (final _ in sheets) <TableColumn>[]];

  final String name;
  final List<TableSheet> sheets;

  /// The columns the lifter chose, of each sheet.
  final List<List<TableColumn>> columns;
  DateOrder order = const DateOrderClear();
  WeightUnit? unit;

  /// A question that was asked stays there with its answer.
  bool asksOrder = false, asksUnit = false;
}

/// This many workouts are listed; the rest is a number.
const _shown = 8;

class TablesScreen extends StatefulWidget {
  const TablesScreen({super.key});

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  final _sources = <_Source>[];
  HistoryPreview? _preview;
  TableFault? _fault;
  bool _reading = false, _saving = false;

  /// Which question the core was asked last: an older answer is not shown.
  int _asked = 0;

  List<HistoryTable> get _tables => [
    for (final source in _sources)
      for (final (i, sheet) in source.sheets.indexed)
        HistoryTable(
          name: sheet.name,
          content: sheet.content,
          order: source.order,
          unit: source.unit,
          columns: source.columns[i],
        ),
  ];

  Future<void> _choose() async {
    final app = context.appRead;
    final ({String name, List<int> bytes})? picked;
    try {
      final file = await app.phone.files.pick(const ['csv', 'tsv', 'txt', 'xlsx']);
      if (file == null || !mounted) return;
      setState(() {
        _reading = true;
        _fault = null;
      });
      // The page shows that it reads before the reading takes its time.
      await WidgetsBinding.instance.endOfFrame;
      picked = file;
      final sheets = readTables(file.name, file.bytes);
      if (!mounted) return;
      await _add(_Source(picked.name, sheets));
    } on TableRefused catch (refused) {
      if (mounted) setState(() => _fault = refused.fault);
    } on Object {
      app.say(TableWords(app.s).fault(TableFault.notATable));
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _paste() async {
    final w = TableWords(context.appRead.s);
    final text = await showFittinSheet<String>(
      context,
      title: w.paste,
      builder: (_) => const _PasteSheet(),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    setState(() => _fault = null);
    await _add(_Source(w.pasted, readTables(w.pasted, utf8.encode(text))));
  }

  Future<void> _add(_Source source) {
    _sources.add(source);
    return _look();
  }

  void _remove(_Source source) {
    _sources.remove(source);
    _look();
  }

  Future<void> _look() async {
    final asked = ++_asked;
    if (_sources.isEmpty) return setState(() => _preview = null);
    setState(() => _reading = true);
    final app = context.appRead;
    final preview = await app.attempt(() => app.core.previewHistory(_tables), retry: again(_look));
    if (!mounted || asked != _asked) return;
    setState(() {
      _reading = false;
      _preview = preview;
      if (preview == null) return;
      for (final (source, _, check) in _checks(preview)) {
        for (final issue in check.issues) {
          if (issue.problem case TableProblemValue(field: TableFieldDate())) {
            source.asksOrder = true;
          }
          if (issue.problem is TableProblemUnit) source.asksUnit = true;
        }
      }
    });
  }

  /// The answers of the core come in the order the tables were sent.
  Iterable<(_Source, int, TableCheck)> _checks(HistoryPreview preview) sync* {
    var at = 0;
    for (final source in _sources) {
      for (var sheet = 0; sheet < source.sheets.length; sheet++) {
        if (at >= preview.tables.length) return;
        yield (source, sheet, preview.tables[at++]);
      }
    }
  }

  Future<void> _import() async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = context.appRead;
    // The way back, where there are backups.
    String? before;
    if (!app.device.isWeb) {
      final backups = await app.attempt(app.core.makeBackup, retry: again(_import));
      if (backups == null) {
        if (mounted) setState(() => _saving = false);
        return;
      }
      before = backups.firstOrNull?.name;
    }
    final done = await app.attempt(() => app.core.importHistory(_tables), retry: again(_import));
    if (!mounted) return;
    setState(() => _saving = false);
    if (done == null) return;
    Navigator.of(context).pop(true);
    await app.refreshHome();
    app.say(
      TableWords(app.s).added(done.added.length),
      action: app.s.t('undo'),
      onAction: before == null ? null : () => restoreBackup(app, before!, undo: false),
      seconds: 10,
    );
  }

  Future<void> _column(_Source source, int sheet, TableCheck check, TableField field) async {
    final w = TableWords(context.appRead.s);
    final now = check.columns.where((one) => one.field == field).firstOrNull?.column;
    final first = switch (source.sheets[sheet].content) {
      TableContentCells(:final rows) => rows.elementAtOrNull(1),
      _ => null,
    };
    final chosen = await showFittinSheet<int>(
      context,
      eyebrow: source.sheets[sheet].name,
      title: w.field(field),
      builder: (context) => SingleChildScrollView(
        child: RowGroup(
          children: [
            for (final (i, heading) in check.header.indexed)
              SettingsRow(
                key: Key('table-column-$i'),
                label: heading.trim().isEmpty ? '${i + 1}' : heading,
                sub: first?.elementAtOrNull(i),
                trailing: now == i
                    ? Icon(Icons.check_rounded, size: 20, color: context.tokens.accent)
                    : const SizedBox.shrink(),
                onTap: () => Navigator.of(context).pop(i),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    source.columns[sheet]
      ..removeWhere((one) => one.field == field)
      ..add(TableColumn(field: field, column: chosen));
    await _look();
  }

  Future<void> _allColumns(_Source source, int sheet, TableCheck check) async {
    final w = TableWords(context.appRead.s);
    final field = await showFittinSheet<TableField>(
      context,
      eyebrow: source.sheets[sheet].name,
      title: w.columns,
      builder: (context) => SingleChildScrollView(
        child: RowGroup(
          children: [
            for (final field in tableFields)
              SettingsRow(
                key: Key('table-field-${field.runtimeType}'),
                label: w.field(field),
                value: _heading(check, field) ?? '—',
                onTap: () => Navigator.of(context).pop(field),
              ),
          ],
        ),
      ),
    );
    if (field != null && mounted) await _column(source, sheet, check, field);
  }

  String? _heading(TableCheck check, TableField field) {
    final at = check.columns.where((one) => one.field == field).firstOrNull?.column;
    return at == null ? null : check.header.elementAtOrNull(at);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = TableWords(s);
    final preview = _preview;
    final fault = _fault;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: s.t('history'), title: w.title),
        if (_sources.isEmpty) ...[
          FittinCard(
            highlight: true,
            child: Text(
              w.intro,
              style: context.type.body.copyWith(color: context.tokens.fgDim, height: 1.5),
            ),
          ),
          const SizedBox(height: Space.x5),
        ],
        if (fault != null) ...[
          WarningBox(w.fault(fault), key: const Key('table-fault')),
          const SizedBox(height: Space.x5),
        ],
        if (_sources.isEmpty) ...[
          PrimaryButton(
            key: const Key('table-file'),
            label: w.chooseFile,
            icon: Icons.table_chart_outlined,
            loading: _reading,
            onPressed: _reading ? null : _choose,
          ),
          const SizedBox(height: Space.x3),
          SecondaryButton(
            key: const Key('table-paste'),
            label: w.paste,
            icon: Icons.content_paste_rounded,
            onPressed: _reading ? null : _paste,
          ),
        ] else ...[
          for (final source in _sources) ...[
            _source(context, w, source, preview),
            const SizedBox(height: Space.x4),
          ],
          Wrap(
            spacing: Space.x4,
            children: [
              TextAction(
                key: const Key('table-file'),
                icon: Icons.add_rounded,
                label: w.addFile,
                onPressed: _reading ? null : _choose,
              ),
              TextAction(
                key: const Key('table-paste'),
                icon: Icons.content_paste_rounded,
                label: w.paste,
                onPressed: _reading ? null : _paste,
              ),
            ],
          ),
          if (preview == null)
            const Padding(
              padding: EdgeInsets.only(top: Space.x5),
              child: SkeletonCard(lines: [0.5, 0.8, 0.7], height: 160),
            )
          else if (preview.tables.every((check) => check.issueCount == 0))
            ..._result(context, w, preview),
        ],
      ],
    );
  }

  Widget _source(BuildContext context, TableWords w, _Source source, HistoryPreview? preview) {
    final t = context.tokens;
    final type = context.type;
    final checks = preview == null
        ? const <(_Source, int, TableCheck)>[]
        : [
            for (final one in _checks(preview))
              if (one.$1 == source) one,
          ];
    return FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  source.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: type.body.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                key: Key('table-remove-${_sources.indexOf(source)}'),
                tooltip: w.removeOf(source.name),
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                icon: Icon(Icons.close_rounded, size: 20, color: t.fgDim),
                onPressed: _saving ? null : () => _remove(source),
              ),
            ],
          ),
          if (source.asksOrder) ...[
            _Question(w.dates),
            FittinSegmented<DateOrder>(
              key: const Key('table-order'),
              value: source.order,
              options: [
                (const DateOrderDayFirst(), w.dayFirst),
                (const DateOrderMonthFirst(), w.monthFirst),
              ],
              onChanged: (order) {
                source.order = order;
                _look();
              },
            ),
            // Only for an answer: before it, it would read as one.
            if (source.order is! DateOrderClear) ...[
              const SizedBox(height: Space.x2),
              Text(
                w.dateExample(day: source.order is DateOrderDayFirst),
                style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
              ),
            ],
          ],
          if (source.asksUnit) ...[
            _Question(w.unit),
            FittinSegmented<WeightUnit?>(
              key: const Key('table-unit'),
              value: source.unit,
              options: const [(WeightUnitKg(), 'kg'), (WeightUnitLbs(), 'lb')],
              onChanged: (unit) {
                source.unit = unit;
                _look();
              },
            ),
          ],
          for (final (_, sheet, check) in checks) ..._sheet(context, w, source, sheet, check),
        ],
      ),
    );
  }

  List<Widget> _sheet(
    BuildContext context,
    TableWords w,
    _Source source,
    int sheet,
    TableCheck check,
  ) {
    final t = context.tokens;
    final type = context.type;
    // What a question above will answer is not listed as well.
    bool asked(TableProblem problem) => switch (problem) {
      TableProblemUnit() => source.unit == null,
      TableProblemValue(field: TableFieldDate()) => source.order is DateOrderClear,
      _ => false,
    };
    final missing = [
      for (final issue in check.issues)
        if (issue.problem case TableProblemColumn(:final field)) field,
    ];
    final rows = [
      for (final issue in check.issues)
        if (issue.problem is! TableProblemColumn && !asked(issue.problem)) issue,
    ];
    final waiting = check.issues.any((issue) => asked(issue.problem));
    final quiet = type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400);
    return [
      const SizedBox(height: Space.x2),
      Row(
        children: [
          Icon(
            check.issueCount == 0 ? Icons.check_circle_outline_rounded : Icons.help_outline_rounded,
            size: 18,
            color: check.issueCount == 0 ? t.success : t.warning,
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(
              [
                if (source.sheets.length > 1) check.name.split(' · ').last,
                check.issueCount == 0
                    ? w.ready
                    // What an answer settles is no fault of the file.
                    : waiting || missing.isNotEmpty
                    ? w.answerFirst
                    : w.count(check.issueCount),
              ].join(' · '),
              style: quiet,
            ),
          ),
          if (check.header.isNotEmpty)
            TextAction(
              key: Key('table-columns-${_sources.indexOf(source)}-$sheet'),
              label: w.columns,
              onPressed: () => _allColumns(source, sheet, check),
            ),
        ],
      ),
      for (final field in missing) ...[
        _Question(w.whichColumn(field)),
        SecondaryButton(
          key: Key('table-choose-${field.runtimeType}'),
          label: w.choose,
          onPressed: () => _column(source, sheet, check, field),
        ),
      ],
      for (final issue in rows)
        Padding(
          padding: const EdgeInsets.only(top: Space.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${w.row(issue.row + source.sheets[sheet].firstRow - 1)}: ${w.problem(issue.problem)}',
                style: type.label.copyWith(color: t.fg),
              ),
              if (issue.cells.any((cell) => cell.isNotEmpty))
                Text(
                  issue.cells.where((cell) => cell.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: quiet,
                ),
            ],
          ),
        ),
      if (rows.isNotEmpty) ...[
        if (!waiting && check.issueCount > check.issues.length)
          Padding(
            padding: const EdgeInsets.only(top: Space.x3),
            child: Text(w.more(check.issueCount - check.issues.length), style: quiet),
          ),
        const SizedBox(height: Space.x3),
        Text(w.fixInFile, style: quiet),
      ],
    ];
  }

  List<Widget> _result(BuildContext context, TableWords w, HistoryPreview preview) {
    final t = context.tokens;
    final type = context.type;
    final fresh = preview.added;
    final quiet = type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400);
    Widget cell(String label, int value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(label),
          const SizedBox(height: Space.x2),
          BigNum('$value'),
        ],
      ),
    );
    return [
      const SizedBox(height: Space.x4),
      FittinCard(
        highlight: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                cell(w.newWorkouts, fresh.length),
                cell(w.same, preview.same),
                if (preview.kept.isNotEmpty) cell(w.kept, preview.kept.length),
              ],
            ),
            // The rows below have no year; a wrong order of the dates shows here.
            if (fresh.isNotEmpty) ...[
              const SizedBox(height: Space.x2),
              Text(_span(context.s, fresh.first, fresh.last), style: quiet),
            ],
            if (preview.kept.isNotEmpty) ...[
              const SizedBox(height: Space.x3),
              Text(w.keptNote, style: quiet),
            ],
          ],
        ),
      ),
      const SizedBox(height: Space.x5),
      if (fresh.isEmpty)
        Text(
          w.nothingNew,
          textAlign: TextAlign.center,
          style: type.body.copyWith(color: t.fgDim),
        )
      else
        PrimaryButton(
          key: const Key('table-import'),
          label: w.import(fresh.length),
          loading: _saving,
          onPressed: _saving || _reading ? null : _import,
        ),
      if (preview.unknown.isNotEmpty) ...[
        SectionLabel(w.unknown),
        Text(preview.unknown.join(', '), style: type.body),
        const SizedBox(height: Space.x1),
        Text(w.unknownNote, style: quiet),
      ],
      if (fresh.isNotEmpty) ...[
        SectionLabel(w.willAdd),
        WorkoutGroup(
          children: [
            for (final card in fresh.reversed.take(_shown)) WorkoutRow(card: card, withMonth: true),
          ],
        ),
        if (fresh.length > _shown)
          Padding(
            padding: const EdgeInsets.only(top: Space.x3),
            child: Text(
              w.moreWorkouts(fresh.length - _shown),
              textAlign: TextAlign.center,
              style: quiet,
            ),
          ),
      ],
    ];
  }
}

/// "January 2023 – March 2023".
String _span(Strings s, WorkoutCard first, WorkoutCard last) {
  String month(WorkoutCard card) => monthText(s, at(card.startedAt).year, at(card.startedAt).month);
  final from = month(first), to = month(last);
  return from == to ? from : s.ms('fromTo', {'from': from, 'to': to});
}

class _Question extends StatelessWidget {
  const _Question(this.text);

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
