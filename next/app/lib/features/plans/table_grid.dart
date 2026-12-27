/// The cells of a table while they are changed: a range of them gets one value, takes the
/// first row down, or is pasted over; rows are added and every step can be taken back.
/// What the cells mean only the core says.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'plan_table_strings.dart';

typedef Cells = List<List<String>>;

/// The most rows of a plan the core takes, and the row with the names.
const mostRows = 501;

/// From one corner to the other; the row with the names is row 0.
@immutable
class CellRange {
  const CellRange(this.row, this.column, [int? toRow, int? toColumn])
    : toRow = toRow ?? row,
      toColumn = toColumn ?? column;

  /// Where it began; the other corner can be on any side of it.
  final int row, column, toRow, toColumn;

  int get top => math.min(row, toRow);
  int get bottom => math.max(row, toRow);
  int get left => math.min(column, toColumn);
  int get right => math.max(column, toColumn);
  int get count => (bottom - top + 1) * (right - left + 1);

  bool has(int row, int column) => row >= top && row <= bottom && column >= left && column <= right;

  CellRange to(int row, int column) => CellRange(this.row, this.column, row, column);
}

/// "A" to "Z", "AA": as a spreadsheet names its columns.
String columnName(int column) => column < 26
    ? String.fromCharCode(65 + column)
    : '${columnName(column ~/ 26 - 1)}${columnName(column % 26)}';

String rangeName(CellRange range) {
  final from = '${columnName(range.left)}${range.top + 1}';
  return range.count == 1 ? from : '$from:${columnName(range.right)}${range.bottom + 1}';
}

/// The cells of CSV text or of what a spreadsheet copies, as the core reads them; null when a
/// quotation mark is never closed.
Cells? cellsOf(String text, {bool keepEmpty = false}) {
  final all = text.startsWith('\uFEFF') ? text.substring(1) : text;
  final separator = all.contains('\t') ? '\t' : ',';
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  void end() {
    row.add(cell.toString().trim());
    cell.clear();
  }

  var quoted = false;
  for (var i = 0; i < all.length; i++) {
    final c = all[i];
    if (c == '"') {
      if (quoted && i + 1 < all.length && all[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (quoted) {
      cell.write(c);
    } else if (c == separator) {
      end();
    } else if (c == '\n') {
      end();
      rows.add(row);
      row = [];
    } else {
      cell.write(c);
    }
  }
  if (quoted) return null;
  end();
  if (row.length > 1 || row.single.isNotEmpty) rows.add(row);
  if (!keepEmpty) rows.removeWhere((row) => row.every((cell) => cell.isEmpty));
  return rows;
}

class TableGrid extends ChangeNotifier {
  TableGrid(Cells cells) : _cells = _even(cells);

  Cells _cells;
  final _past = <Cells>[], _ahead = <Cells>[];
  CellRange? _range;

  /// While the same cells are typed into it is one step.
  bool _typing = false;

  Cells get cells => _cells;
  int get rows => _cells.length;
  int get columns => _cells.isEmpty ? 0 : _cells.first.length;
  CellRange? get range => _range;
  bool get canUndo => _past.isNotEmpty;

  /// Every row as long as the longest.
  static Cells _even(Cells cells) {
    final width = cells.fold(0, (most, row) => math.max(most, row.length));
    return [
      for (final row in cells) [...row, for (var i = row.length; i < width; i++) ''],
    ];
  }

  void select(CellRange? range) {
    _range = range;
    _typing = false;
    notifyListeners();
  }

  void _set(Cells cells, {bool typing = false}) {
    if (!(typing && _typing)) {
      _past.add(_cells);
      if (_past.length > 40) _past.removeAt(0);
    }
    _typing = typing;
    _ahead.clear();
    _cells = cells;
    notifyListeners();
  }

  Cells _with(String Function(int row, int column, String now) value) => [
    for (final (i, row) in _cells.indexed) [for (final (j, cell) in row.indexed) value(i, j, cell)],
  ];

  /// The same in every cell of the range.
  void write(String value) {
    final range = _range;
    if (range == null) return;
    _set(_with((i, j, now) => range.has(i, j) ? value : now), typing: true);
  }

  /// The first row of the range in all rows below it.
  void fillDown() {
    final range = _range;
    if (range == null || range.top == range.bottom) return;
    final first = _cells[range.top];
    _set(_with((i, j, now) => range.has(i, j) ? first[j] : now));
  }

  /// [cells] from the first cell of the range on, with new rows when they need them. What
  /// goes over the last column is left out.
  void paste(Cells cells) {
    final range = _range;
    if (range == null || cells.isEmpty) return;
    final last = math.min(mostRows, range.top + cells.length);
    String? put(int row, int column) =>
        row < 0 || column < 0 ? null : cells.elementAtOrNull(row)?.elementAtOrNull(column);
    final grown = [..._cells, for (var i = rows; i < last; i++) List.filled(columns, '')];
    _set([
      for (final (i, row) in grown.indexed)
        [for (final (j, now) in row.indexed) put(i - range.top, j - range.left) ?? now],
    ]);
  }

  void addRow(List<String> row) {
    if (rows >= mostRows) return;
    _set(_even([..._cells, row]));
  }

  void undo() => _step(_past, _ahead);
  void redo() => _step(_ahead, _past);

  void _step(List<Cells> from, List<Cells> to) {
    if (from.isEmpty) return;
    to.add(_cells);
    _cells = from.removeLast();
    final range = _range;
    if (range != null && (range.bottom >= rows || range.right >= columns)) _range = null;
    _typing = false;
    notifyListeners();
  }
}

/// This many rows at once: all of a long table would be thousands of cells.
const _page = 20;

/// The table, wider than the phone when it has to be. A tap chooses a cell.
class TableGridView extends StatefulWidget {
  const TableGridView({
    super.key,
    required this.words,
    required this.grid,
    required this.wrong,
    required this.onCell,
  });

  final PlanTableWords words;
  final TableGrid grid;

  /// The cells the core cannot read, by row and column; -1 is the whole row.
  final Set<(int, int)> wrong;
  final void Function(int row, int column) onCell;

  @override
  State<TableGridView> createState() => _TableGridViewState();
}

class _TableGridViewState extends State<TableGridView> {
  int _first = 1;
  final _corner = GlobalKey();
  (int, int)? _shown;

  @override
  void didUpdateWidget(TableGridView old) {
    super.didUpdateWidget(old);
    _show();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The keys took their place: the cell moves above them.
    MediaQuery.viewInsetsOf(context);
    _shown = null;
    _show();
  }

  /// The rows with the chosen cell, and never past the end.
  void _show() {
    final row = widget.grid.range?.toRow;
    if (row != null && row > 0 && (row < _first || row >= _first + _page)) {
      _first = (row - 1) ~/ _page * _page + 1;
    }
    if (_first >= widget.grid.rows) _first = 1;
    final range = widget.grid.range;
    final at = range == null ? null : (range.toRow, range.toColumn);
    if (at == _shown) return;
    _shown = at;
    if (at == null) return;
    // Once the line for the value stands at the bottom, the cell is brought above it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cell = _corner.currentContext;
      if (!mounted || cell == null) return;
      for (final edge in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(cell, alignmentPolicy: edge);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final grid = widget.grid;
    final last = math.min(grid.rows, _first + _page);
    final scaler = MediaQuery.textScalerOf(context);
    final style = DefaultTextStyle.of(context).style
        .merge(type.label.copyWith(fontWeight: FontWeight.w400, fontFeatures: tabular));
    final named = style.copyWith(fontWeight: FontWeight.w600);
    double width(int column) {
      var most = 0.0;
      for (final row in [0, for (var i = _first; i < last; i++) i]) {
        final painter = TextPainter(
          text: TextSpan(text: grid.cells[row][column], style: row == 0 ? named : style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        most = math.max(most, painter.width);
        painter.dispose();
      }
      // And the lines at its sides.
      return (most.ceilToDouble() + Space.x3 * 2 + 4).clamp(56.0, 200.0);
    }

    final widths = [for (var i = 0; i < grid.columns; i++) width(i)];
    final numbers = 20.0 + scaler.scale(12);
    Widget cell(int row, int column) {
      final chosen = grid.range?.has(row, column) ?? false;
      final wrong = widget.wrong.contains((row, column)) || widget.wrong.contains((row, -1));
      final text = grid.cells[row][column];
      return Pressable(
        key: Key('grid-$row-$column'),
        onTap: () => widget.onCell(row, column),
        haptic: Haptic.selection,
        pressedScale: 1,
        selected: chosen,
        semanticLabel:
            '${columnName(column)}${row + 1}, ${grid.cells.first[column]}: '
            '${text.isEmpty ? widget.words.emptyCell : text}'
            '${wrong ? ', ${widget.words.cannotRead}' : ''}',
        excludeChildSemantics: true,
        child: Container(
          key: row == grid.range?.toRow && column == grid.range?.toColumn ? _corner : null,
          width: widths[column],
          height: Targets.min,
          padding: const EdgeInsets.symmetric(horizontal: Space.x3),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: chosen
                ? t.accentDim
                : wrong
                ? t.warning.withValues(alpha: 0.14)
                : null,
            border: Border(
              // Beside the numbers there is a line that stays.
              left: column == 0
                  ? BorderSide.none
                  : BorderSide(color: t.divider, width: hairline(context)),
              top: BorderSide(color: t.divider, width: hairline(context)),
              bottom: BorderSide(
                color: wrong ? t.warning : t.divider.withValues(alpha: 0),
                width: 1.5,
              ),
            ),
          ),
          child: Text(
            key: Key('cell-$row-$column'),
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (row == 0 ? named : style).copyWith(
              color: chosen
                  ? t.accent
                  : row == 0
                  ? t.fgDim
                  : t.fg,
            ),
          ),
        ),
      );
    }

    final shown = [0, for (var row = _first; row < last; row++) row];
    Widget number(int row) => Container(
      width: numbers,
      height: Targets.min,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: t.divider, width: hairline(context)),
          top: BorderSide(color: t.divider, width: hairline(context)),
        ),
      ),
      child: Text('${row + 1}', style: style.copyWith(color: t.fgMuted, fontSize: 12)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          key: const Key('plan-grid'),
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.card),
            // The numbers of the rows stay while the cells go sideways.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Column(children: [for (final row in shown) number(row)])),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final row in shown)
                          Row(
                            children: [
                              for (var column = 0; column < grid.columns; column++)
                                cell(row, column),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (grid.rows - 1 > _page)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                key: const Key('grid-before'),
                tooltip: widget.words.rowsBefore,
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: _first == 1 ? null : () => setState(() => _first -= _page),
              ),
              Text(
                widget.words.rowsOf(_first + 1, last, grid.rows),
                style: style.copyWith(color: t.fgDim),
              ),
              IconButton(
                key: const Key('grid-after'),
                tooltip: widget.words.rowsAfter,
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: last >= grid.rows ? null : () => setState(() => _first += _page),
              ),
            ],
          ),
      ],
    );
  }
}
