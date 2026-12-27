/// A plan from a table: a file, pasted cells or an empty table; its cells are changed here,
/// the core says what it cannot read, and below stands what it becomes. With [day] its
/// exercises go into a day that is being edited. Nothing is saved before the button.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show Clipboard;
import 'package:material_ui/material_ui.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart' hide listEquals;
import '../../design/design.dart';
import '../../widgets/table_files.dart';
import '../../widgets/table_parts.dart';
import '../../widgets/table_words.dart';
import 'editor/editor_api.dart';
import 'editor/editor_words.dart';
import 'editor/plan_draft.dart';
import 'plan_detail_screen.dart';
import 'plan_table_strings.dart';
import 'plans_strings.dart';
import 'table_grid.dart';

/// The exercises of a table for the day called [day]; null when it was left.
Future<List<SlotForm>?> exercisesFromTable(BuildContext context, {required String day}) =>
    Navigator.of(context)
        .push(MaterialPageRoute<List<SlotForm>>(builder: (_) => PlanTableScreen(day: day)));

class PlanTableScreen extends StatefulWidget {
  const PlanTableScreen({super.key, this.day});

  final String? day;

  @override
  State<PlanTableScreen> createState() => _PlanTableScreenState();
}

class _PlanTableScreenState extends State<PlanTableScreen> {
  final _newId = 'user-program:${newId()}';
  final _value = TextEditingController();
  final _focus = FocusNode();

  String _name = '';
  List<TableSheet> _sheets = const [];
  int _sheet = 0;
  TableGrid? _grid;
  List<TableColumn> _columns = [];
  WeightUnit? _unit;

  /// A question that was asked stays there with its answer.
  bool _asksUnit = false;

  /// The next cell that is tapped is the other corner.
  bool _choosingTo = false;
  TableFault? _fault;
  TableProblem? _refused;
  PlanTable? _plan;

  /// An empty new plan: the table goes into it, and its words are shown with it.
  PlanDraft? _base;
  bool _reading = false, _saving = false;
  int _asked = 0;
  Timer? _later;

  @override
  void dispose() {
    _later?.cancel();
    _grid?.dispose();
    _value.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---- Where the cells come from ----

  Future<void> _choose() async {
    final app = context.appRead;
    try {
      final file = await app.phone.files.pick(const ['csv', 'tsv', 'txt', 'xlsx']);
      if (file == null || !mounted) return;
      setState(() => _reading = true);
      // The page shows that it reads before the reading takes its time.
      await WidgetsBinding.instance.endOfFrame;
      final sheets = readTables(file.name, file.bytes);
      if (!mounted) return;
      final dot = file.name.lastIndexOf('.');
      _open(dot > 0 ? file.name.substring(0, dot) : file.name, sheets);
    } on TableRefused catch (refused) {
      if (mounted) setState(() => _fault = refused.fault);
    } on Object {
      if (mounted) setState(() => _fault = TableFault.notATable);
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _paste() async {
    final text = await pasteCells(context);
    if (text == null || text.trim().isEmpty || !mounted) return;
    _open(PlanTableWords(context.appRead.s).emptyName, readTables('', utf8.encode(text)));
  }

  void _startEmpty() {
    final app = context.appRead;
    final w = PlanTableWords(app.s);
    final pounds = app.home?.settings.unit == const WeightUnitLbs();
    _name = w.emptyName;
    _sheets = const [];
    _use([
      [
        for (final name in w.columns)
          name == 'kg' && pounds
              ? 'lb'
              : name == '公斤' && pounds
              ? '磅'
              : name,
      ],
      _nextRow(null),
    ]);
    _tap(1, 1);
  }

  void _open(String name, List<TableSheet> sheets) {
    _name = name;
    _sheets = sheets;
    _show(0);
  }

  void _show(int sheet) {
    _sheet = sheet;
    final cells = switch (_sheets[sheet].content) {
      TableContentText(:final text) => cellsOf(text),
      TableContentCells(:final rows) => rows,
      _ => const <List<String>>[],
    };
    if (cells == null) {
      return setState(() {
        _fault = null;
        _refused = const TableProblemUnclosed();
      });
    }
    // One row more than it takes, so that the core can say so.
    _use(cells.take(mostRows + 1).toList());
  }

  void _use(Cells cells) {
    _grid?.dispose();
    _grid = TableGrid(cells)..addListener(_changed);
    _columns = [];
    _unit = null;
    _asksUnit = false;
    _choosingTo = false;
    _fault = null;
    _refused = null;
    _plan = null;
    _look();
  }

  // ---- What the core says about them ----

  Cells? _seen;

  void _changed() {
    setState(() {});
    if (identical(_grid!.cells, _seen)) return;
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 300), _look);
  }

  Future<void> _look() async {
    final grid = _grid;
    if (grid == null || !mounted) return;
    final asked = ++_asked;
    _seen = grid.cells;
    setState(() => _reading = true);
    final app = context.appRead;
    final answer = await app.attempt(() async {
      final base = _base ?? PlanDraft.of(await app.core.programForm(null));
      final read = await app.core.ask(
        RequestReadPlanTable(
          table: HistoryTable(
            name: _name,
            content: TableContentCells(rows: grid.cells, from1904: false),
            order: const DateOrderClear(),
            unit: _unit,
            columns: _columns,
          ),
        ),
      );
      return (base, (read as ResponsePlanTable).value);
    }, retry: again(_look));
    if (!mounted || asked != _asked) return;
    setState(() {
      _reading = false;
      if (answer == null) return;
      final (base, plan) = answer;
      _base = base;
      _plan = plan;
      if (plan.check.issues.any((issue) => issue.problem is TableProblemUnit)) _asksUnit = true;
    });
  }

  /// The cells that cannot be read. The rows of the core count from 1, with the names.
  Set<(int, int)> get _wrong {
    final check = _plan?.check;
    if (check == null) return const {};
    int column(TableField field) =>
        check.columns.where((one) => one.field == field).firstOrNull?.column ?? -1;
    return {
      for (final issue in check.issues)
        if (issue.problem case TableProblemValue(:final field)) (issue.row - 1, column(field)),
    };
  }

  // ---- The cells ----

  void _tap(int row, int column) {
    final grid = _grid!;
    final range = grid.range;
    if (_choosingTo && range != null) {
      _choosingTo = false;
      return grid.select(range.to(row, column));
    }
    grid.select(CellRange(row, column));
    final text = grid.cells[row][column];
    _value.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
    _focus.requestFocus();
  }

  /// Along the row, then to the first cell of the next.
  void _next() {
    final grid = _grid!;
    final range = grid.range;
    if (range == null) return;
    if (range.right + 1 < grid.columns) return _tap(range.top, range.right + 1);
    if (range.top + 1 < grid.rows) return _tap(range.top + 1, 0);
    _done();
  }

  void _done() {
    _choosingTo = false;
    _focus.unfocus();
    _grid?.select(null);
  }

  /// Like the last one without its exercise: the same day, sets, reps and rest.
  List<String> _nextRow(List<String>? last) {
    final w = PlanTableWords(context.appRead.s);
    if (last == null) return [for (var i = 0; i < w.columns.length; i++) i == 2 ? '3' : ''];
    final check = _plan?.check;
    int? of(TableField field) =>
        check?.columns.where((one) => one.field == field).firstOrNull?.column;
    final kept = {
      of(const TableFieldWorkout()),
      of(const TableFieldSets()),
      of(const TableFieldReps()),
      of(const TableFieldUnit()),
      of(const TableFieldRest()),
    };
    return [for (final (i, cell) in last.indexed) kept.contains(i) ? cell : ''];
  }

  void _addRow() {
    final grid = _grid!;
    final row = _nextRow(grid.rows > 1 ? grid.cells.last : null);
    grid.addRow([for (var i = 0; i < grid.columns; i++) row.elementAtOrNull(i) ?? '']);
    final exercise = _plan?.check.columns
        .where((one) => one.field == const TableFieldExercise())
        .firstOrNull
        ?.column;
    _choosingTo = false;
    _tap(grid.rows - 1, exercise ?? 0);
  }

  Future<void> _pasteOver() async {
    final app = context.appRead;
    final w = PlanTableWords(app.s);
    String text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    } on Object {
      text = '';
    }
    if (!mounted) return;
    final cells = cellsOf(text, keepEmpty: true);
    if (text.trim().isEmpty || cells == null) return app.say(w.nothingCopied);
    final range = _grid!.range!;
    _grid!.paste(cells);
    _value.text = _grid!.cells[range.top][range.left];
  }

  void _undo() {
    final grid = _grid!..undo();
    final range = grid.range;
    if (range != null) _value.text = grid.cells[range.top][range.left];
    final app = context.appRead;
    app.say(
      PlanTableWords(app.s).undone,
      action: PlanTableWords(app.s).redo,
      onAction: () => mounted ? _grid?.redo() : null,
    );
  }

  // ---- Questions ----

  Future<void> _column(TableField field) async {
    final check = _plan!.check;
    final chosen = await chooseColumn(
      context,
      table: _name,
      check: check,
      field: field,
      sample: _grid!.cells.elementAtOrNull(1),
    );
    if (chosen == null || !mounted) return;
    _columns = [
      ..._columns.where((one) => one.field != field),
      TableColumn(field: field, column: chosen),
    ];
    await _look();
  }

  Future<void> _allColumns() async {
    final field = await chooseField(context, table: _name, check: _plan!.check, fields: planFields);
    if (field != null && mounted) await _column(field);
  }

  // ---- What it becomes ----

  PlanDraft _draft(PlanDraft base, List<DayForm> days) {
    final form = base.form;
    final block = form.blocks.first;
    return PlanDraft.of(
      form.copyWith(
        name: form.name.copyWith(text: _name.trim()),
        blocks: [
          block.copyWith(weeks: [block.weeks.first.copyWith(days: days)]),
        ],
      ),
    );
  }

  Future<void> _make() async {
    final base = _base, plan = _plan;
    if (base == null || plan == null || _saving) return;
    final slots = [for (final day in plan.days) ...day.slots];
    if (widget.day != null) return Navigator.of(context).pop(slots);
    final app = context.appRead;
    setState(() => _saving = true);
    final answer = await app.attempt(
      () => app.core.saveProgram(_draft(base, plan.days).form, newId: _newId),
      retry: again(_make),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (answer) {
      case ResponseSavedProgram(:final value):
        final navigator = Navigator.of(context);
        await app.refreshHome();
        navigator.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => PlanDetailScreen(id: value.id)),
        );
        app.say(PlanTableWords(app.s).made(value.name));
      case ResponseProgramProblems(:final value) when value.isNotEmpty:
        app.say(faultText(app.s, value.first.problem));
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = PlanTableWords(s);
    final grid = _grid;
    final fault = _fault;
    final refused = _refused;
    final words = TableWords(s);
    final into = widget.day;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: PageScaffold(
        layout: PageLayout.detail,
        bottomBar: grid?.range == null ? null : _dock(context, w, grid!),
        children: [
          ScreenHeader(
            back: true,
            eyebrow: into ?? s.ps('libTitle'),
            title: into == null ? w.title : w.addTitle,
            trailing: [
              if (grid != null && grid.canUndo)
                GlassIconButton(
                  key: const Key('table-undo'),
                  icon: Icons.undo_rounded,
                  tooltip: s.t('undo'),
                  onPressed: _undo,
                ),
            ],
          ),
          if (fault != null || refused != null) ...[
            WarningBox(
              fault != null ? words.fault(fault) : words.problem(refused!),
              key: const Key('table-fault'),
            ),
            const SizedBox(height: Space.x5),
          ],
          if (grid == null) ..._start(context, w, words) else ..._table(context, w, words, grid),
        ],
      ),
    );
  }

  List<Widget> _start(BuildContext context, PlanTableWords w, TableWords words) => [
    FittinCard(
      highlight: true,
      child: Text(
        w.intro,
        style: context.type.body.copyWith(color: context.tokens.fgDim, height: 1.5),
      ),
    ),
    const SizedBox(height: Space.x5),
    PrimaryButton(
      key: const Key('table-file'),
      label: words.chooseFile,
      icon: Icons.table_chart_outlined,
      loading: _reading,
      onPressed: _reading ? null : _choose,
    ),
    const SizedBox(height: Space.x3),
    SecondaryButton(
      key: const Key('table-paste'),
      label: words.paste,
      icon: Icons.content_paste_rounded,
      onPressed: _reading ? null : _paste,
    ),
    const SizedBox(height: Space.x2),
    TextAction(key: const Key('table-empty'), label: w.startEmpty, onPressed: _startEmpty),
  ];

  List<Widget> _table(BuildContext context, PlanTableWords w, TableWords words, TableGrid grid) {
    final t = context.tokens;
    final type = context.type;
    final quiet = type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400);
    final plan = _plan;
    final check = plan?.check;
    final missing = [
      for (final issue in check?.issues ?? const <TableIssue>[])
        if (issue.problem case TableProblemColumn(:final field)) field,
    ];
    final rows = [
      for (final issue in check?.issues ?? const <TableIssue>[])
        if (issue.problem is! TableProblemColumn && issue.problem is! TableProblemUnit) issue,
    ];
    final fine = check != null && check.issueCount == 0;
    return [
      if (_sheets.length > 1) ...[
        Eyebrow(w.sheet),
        const SizedBox(height: Space.x2),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            for (final (i, sheet) in _sheets.indexed)
              ChoiceChip(
                key: Key('table-sheet-$i'),
                label: Text(sheet.name.split(' · ').last),
                selected: i == _sheet,
                onSelected: (_) => _show(i),
              ),
          ],
        ),
        const SizedBox(height: Space.x4),
      ],
      Row(
        children: [
          Icon(
            fine ? Icons.check_circle_outline_rounded : Icons.help_outline_rounded,
            size: 18,
            color: fine ? t.success : t.warning,
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(
              check == null
                  ? '…'
                  : fine
                  ? words.ready
                  : rows.isEmpty
                  ? words.answerFirst
                  : words.count(check.issueCount),
              key: const Key('table-state'),
              style: quiet,
            ),
          ),
          if (check != null && check.header.isNotEmpty)
            TextAction(
              key: const Key('table-columns'),
              label: words.columns,
              onPressed: _allColumns,
            ),
        ],
      ),
      if (_asksUnit) ...[
        TableQuestion(words.unit),
        FittinSegmented<WeightUnit?>(
          key: const Key('table-unit'),
          value: _unit,
          options: const [(WeightUnitKg(), 'kg'), (WeightUnitLbs(), 'lb')],
          onChanged: (unit) {
            _unit = unit;
            _look();
          },
        ),
        const SizedBox(height: Space.x4),
      ],
      for (final field in missing) ...[
        TableQuestion(words.whichColumn(field)),
        SecondaryButton(
          key: Key('table-choose-${field.runtimeType}'),
          label: words.choose,
          onPressed: () => _column(field),
        ),
        const SizedBox(height: Space.x4),
      ],
      const SizedBox(height: Space.x2),
      TableGridView(words: w, grid: grid, wrong: _wrong, onCell: _tap),
      Wrap(
        spacing: Space.x4,
        children: [
          TextAction(
            key: const Key('table-row'),
            icon: Icons.add_rounded,
            label: w.addRow,
            onPressed: grid.rows >= mostRows ? null : _addRow,
          ),
          TextAction(
            key: const Key('table-other'),
            icon: Icons.table_chart_outlined,
            label: w.otherTable,
            onPressed: () {
              _done();
              setState(() {
                _later?.cancel();
                _asked++;
                _grid?.dispose();
                _grid = null;
                _plan = null;
                _reading = false;
              });
            },
          ),
        ],
      ),
      // Each is one tap from its cell.
      for (final issue in rows.take(5))
        Pressable(
          key: Key('table-issue-${issue.row}'),
          onTap: () {
            final cell = _wrong.where((one) => one.$1 == issue.row - 1).firstOrNull;
            _choosingTo = false;
            if (issue.row - 1 < grid.rows) _tap(issue.row - 1, (cell?.$2 ?? 0).clamp(0, 999));
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Targets.min),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${words.row(issue.row)}: ${words.issue(issue, check!.columns)}',
                style: type.label.copyWith(color: t.fg),
              ),
            ),
          ),
        ),
      if (rows.isNotEmpty && check!.issueCount > 5)
        Text(words.more(check.issueCount - 5), style: quiet),
      if (plan != null && fine) ..._result(context, w, words, plan),
    ];
  }

  List<Widget> _result(BuildContext context, PlanTableWords w, TableWords words, PlanTable plan) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final quiet = type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400);
    final base = _base;
    if (base == null || plan.days.isEmpty) {
      return [
        const SizedBox(height: Space.x5),
        Text(
          w.nothingYet,
          textAlign: TextAlign.center,
          style: type.body.copyWith(color: t.fgDim),
        ),
      ];
    }
    final draft = _draft(base, plan.days);
    final count = plan.days.fold(0, (sum, day) => sum + day.slots.length);
    return [
      SectionLabel(w.becomes),
      for (final (i, day) in plan.days.indexed) ...[
        if (i > 0) const SizedBox(height: Space.cardGap),
        FittinCard(
          key: Key('table-day-${i + 1}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(day.name.text.isEmpty ? w.day(i + 1) : day.name.text, style: type.heading),
              for (final slot in day.slots) ...[
                const SizedBox(height: Space.x3),
                Text(slot.name.text, style: type.body.copyWith(fontWeight: FontWeight.w500)),
                for (final line in workLines(s, draft, slot, slot.groups))
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(line.load, style: type.label.copyWith(color: t.fgMuted)),
                      ),
                      const SizedBox(width: Space.x3),
                      Text(line.sets, style: type.numInline),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ],
      if (plan.unknown.isNotEmpty) ...[
        SectionLabel(words.unknown),
        Text(plan.unknown.join(', '), style: type.body),
        const SizedBox(height: Space.x1),
        Text(words.unknownNote, style: quiet),
      ],
      const SizedBox(height: Space.x5),
      PrimaryButton(
        key: const Key('table-make'),
        label: widget.day == null ? w.make : w.add(count),
        loading: _saving,
        // What is typed is read first.
        onPressed: _saving || _reading || !identical(_seen, _grid?.cells) ? null : _make,
      ),
    ];
  }

  /// The value of the chosen cells, and what can be done with them.
  Widget _dock(BuildContext context, PlanTableWords w, TableGrid grid) {
    final t = context.tokens;
    final type = context.type;
    final range = grid.range!;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return Container(
      key: const Key('table-dock'),
      decoration: BoxDecoration(
        color: t.surfaceSolid,
        border: Border(
          top: BorderSide(color: t.borderSubtle, width: hairline(context)),
        ),
      ),
      padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _choosingTo ? w.tapLast : '${rangeName(range)} · ${w.cellsChosen(range.count)}',
                  key: const Key('table-range'),
                  style: type.label.copyWith(color: _choosingTo ? t.accent : t.fgDim),
                ),
              ),
              TextAction(key: const Key('table-done'), label: w.done, onPressed: _done),
            ],
          ),
          TextField(
            key: const Key('table-value'),
            controller: _value,
            focusNode: _focus,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            onChanged: grid.write,
            // The keys stay for the next cell.
            onEditingComplete: _next,
            style: type.body,
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextAction(
                key: const Key('table-to'),
                icon: Icons.select_all_rounded,
                label: w.chooseTo,
                accent: _choosingTo,
                onPressed: () {
                  _focus.unfocus();
                  setState(() => _choosingTo = !_choosingTo);
                },
              ),
              TextAction(
                key: const Key('table-fill'),
                icon: Icons.south_rounded,
                label: w.fillDown,
                onPressed: range.top == range.bottom ? null : grid.fillDown,
              ),
              TextAction(
                key: const Key('table-over'),
                icon: Icons.content_paste_rounded,
                label: w.pasteCells,
                onPressed: _pasteOver,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
