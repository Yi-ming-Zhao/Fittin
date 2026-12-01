import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../domain/plan_table.dart';
import '../../domain/plan_grid_range.dart';

class PlanTableImport extends StatefulWidget {
  const PlanTableImport({super.key, required this.zh});
  final bool zh;
  @override
  State<PlanTableImport> createState() => _ImportState();
}

class _ImportState extends State<PlanTableImport> {
  final input = TextEditingController();
  List<PlanTableRow> rows = [];
  String? error;
  bool reading = false, grid = false;
  int page = 0, revision = 0;
  List<List<String>> cells = [];
  final past = <List<List<String>>>[], next = <List<List<String>>>[];
  List<List<String>> clone(List<List<String>> t) => [
    for (final r in t) [...r],
  ];
  void change(void Function() f, {bool redraw = true}) {
    past.add(clone(cells));
    if (past.length > 40) past.removeAt(0);
    next.clear();
    f();
    if (redraw) revision++;
    setState(() {
      rows = [];
      error = null;
    });
  }

  void restore(bool back) {
    final from = back ? past : next, to = back ? next : past;
    if (from.isEmpty) return;
    setState(() {
      to.add(clone(cells));
      cells = from.removeLast();
      revision++;
      rows = [];
      error = null;
      page = 0;
    });
  }

  List<String> rowCells(PlanTableRow r) => [
    r.name,
    '${r.sets}',
    '${r.reps}',
    '${r.kg}',
    '${r.rest}',
    r.rpe?.toString() ?? '',
  ];
  void enterGrid() {
    setState(() {
      grid = true;
      cells = rows.isEmpty
          ? [
              ['', '3', '8', '0', '120', ''],
            ]
          : rows.map(rowCells).toList();
      past.clear();
      next.clear();
      page = 0;
      revision++;
      rows = [];
    });
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void preview(List<List<String>> table) {
    try {
      final r = PlanTable.parse(table);
      setState(() {
        rows = r;
        if (grid) {
          cells = r.map(rowCells).toList();
          page = 0;
          revision++;
        }
        error = null;
      });
    } catch (e) {
      setState(() {
        rows = [];
        error = e.toString();
      });
    }
  }

  Future<void> file() async {
    setState(() => reading = true);
    try {
      final f = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Spreadsheet',
            extensions: ['csv', 'tsv', 'xlsx'],
            mimeTypes: [
              'text/csv',
              'text/tab-separated-values',
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            ],
            uniformTypeIdentifiers: [
              'public.comma-separated-values-text',
              'org.openxmlformats.spreadsheetml.sheet',
            ],
          ),
        ],
      );
      if (f == null || !mounted) return;
      if (await f.length() > 4 * 1024 * 1024) {
        throw const FormatException('4 MB');
      }
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      late final List<List<String>> data;
      if (f.name.toLowerCase().endsWith('.xlsx')) {
        final book = PlanTable.workbook(bytes), names = book.names;
        final selected = names.length == 1
            ? 0
            : await showModalBottomSheet<int>(
                context: context,
                useSafeArea: true,
                builder: (ctx) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      ListTile(
                        title: Text(
                          widget.zh ? '选择训练工作表' : 'Choose a training worksheet',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      for (final (i, name) in names.indexed)
                        ListTile(
                          title: Text(name),
                          onTap: () => Navigator.pop(ctx, i),
                        ),
                    ],
                  ),
                ),
              );
        if (selected == null || !mounted) return;
        data = book.rows(selected);
      } else {
        data = PlanTable.text(utf8.decode(bytes));
      }
      preview(data);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          rows = [];
        });
      }
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  Future<void> editRange() async {
    final zh = widget.zh;
    var address = 'A${page * 10 + 1}', mode = 'value', value = '';
    final modified = await showModalBottomSheet<List<List<String>>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final selection = PlanGridRange.parse(address, cells.length);
          List<List<String>>? proposal;
          if (selection != null) {
            try {
              final input = mode == 'value'
                  ? [
                      [value.trim()],
                    ]
                  : mode == 'paste'
                  ? PlanTable.text(value)
                  : <List<String>>[];
              proposal = selection.apply(cells, mode, input);
            } on FormatException {
              proposal = null;
            }
          }
          var changed = 0;
          String? first;
          if (proposal != null && selection != null) {
            for (var i = selection.r0; i <= selection.r1; i++) {
              for (var j = selection.c0; j <= selection.c1; j++) {
                if (cells[i][j] != proposal[i][j]) {
                  changed++;
                  first ??=
                      '${String.fromCharCode(65 + j)}${i + 1}: ${cells[i][j]} → ${proposal[i][j]}';
                }
              }
            }
          }
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                16 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    zh ? '编辑选区' : 'Edit cell range',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  TextFormField(
                    initialValue: address,
                    decoration: InputDecoration(
                      labelText: zh ? '选区（例如 B2:D5）' : 'Range (e.g. B2:D5)',
                      errorText: selection == null
                          ? (zh
                                ? '选区须在已有的 A–F 列和行内'
                                : 'Use existing rows and columns A–F')
                          : null,
                    ),
                    onChanged: (v) => update(() => address = v),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final p in [
                        ('value', zh ? '同一个值' : 'Set value'),
                        ('fill', zh ? '向下填充' : 'Fill down'),
                        ('paste', zh ? '粘贴矩形' : 'Paste cells'),
                      ])
                        ChoiceChip(
                          label: Text(p.$2),
                          selected: mode == p.$1,
                          onSelected: (_) => update(() => mode = p.$1),
                        ),
                    ],
                  ),
                  if (mode != 'fill')
                    TextFormField(
                      initialValue: value,
                      minLines: 1,
                      maxLines: mode == 'paste' ? 5 : 1,
                      decoration: InputDecoration(
                        labelText: mode == 'paste'
                            ? (zh
                                  ? '粘贴与选区同样大小的表格'
                                  : 'Paste matching rows and columns')
                            : (zh ? '新的值' : 'New value'),
                      ),
                      onChanged: (v) => update(() => value = v),
                    ),
                  if (mode == 'fill')
                    Text(
                      zh
                          ? '将选区第一行逐列复制到下方。'
                          : 'Copy the first selected row down each column.',
                    ),
                  if (selection != null && proposal == null)
                    Text(
                      mode == 'value'
                          ? (zh
                                ? '请输入必填值。'
                                : 'Enter a value for required cells.')
                          : zh
                          ? '粘贴的行列与选区不一致，未改动。'
                          : 'Dimensions do not match. Nothing changed.',
                    ),
                  if (first != null) Text(first),
                  FilledButton(
                    onPressed: changed == 0
                        ? null
                        : () => Navigator.pop(ctx, proposal),
                    child: Text(
                      zh ? '应用到 $changed 格' : 'Apply to $changed cells',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || modified == null) return;
    change(() => cells = modified);
  }

  @override
  Widget build(BuildContext context) {
    final zh = widget.zh;
    return Scaffold(
      appBar: AppBar(title: Text(zh ? '表格编排' : 'Plan from a table')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              zh
                  ? '粘贴单元格，或选择 Excel 工作表。重量列可写 kg 或 lb；混用时加「单位」列，预览统一为 kg。'
                  : 'Paste cells or choose an Excel sheet. Label weight kg or lb, or use a unit column for mixed rows. Preview is in kg.',
            ),
            TextField(
              controller: input,
              minLines: 4,
              maxLines: 12,
              onChanged: (_) {
                if (rows.isNotEmpty) setState(() => rows = []);
              },
              decoration: const InputDecoration(
                hintText: 'Bench press  ⇥  3  ⇥  8  ⇥  60',
              ),
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: reading
                      ? null
                      : () {
                          try {
                            preview(PlanTable.text(input.text));
                          } catch (e) {
                            setState(() => error = e.toString());
                          }
                        },
                  child: Text(zh ? '预览粘贴内容' : 'Preview paste'),
                ),
                TextButton(
                  onPressed: reading ? null : file,
                  child: const Text('CSV / XLSX'),
                ),
              ],
            ),
            if (!grid)
              OutlinedButton.icon(
                onPressed: enterGrid,
                icon: const Icon(Icons.grid_on),
                label: Text(zh ? '打开表格编辑器' : 'Edit in grid'),
              ),
            if (grid) ...[
              Wrap(
                children: [
                  IconButton(
                    tooltip: zh ? '撤销' : 'Undo',
                    onPressed: past.isEmpty ? null : () => restore(true),
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: zh ? '重做' : 'Redo',
                    onPressed: next.isEmpty ? null : () => restore(false),
                    icon: const Icon(Icons.redo),
                  ),
                  TextButton(
                    onPressed: editRange,
                    child: Text(zh ? '批量编辑选区' : 'Edit cell range'),
                  ),
                  TextButton(
                    onPressed: cells.length >= 500
                        ? null
                        : () => change(() {
                            cells.add(['', '3', '8', '0', '120', '']);
                            page = (cells.length - 1) ~/ 10;
                          }),
                    child: Text(zh ? '加一行' : 'Add row'),
                  ),
                  if (cells.length > 10) ...[
                    IconButton(
                      onPressed: page == 0
                          ? null
                          : () => setState(() => page--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('${page + 1}/${(cells.length / 10).ceil()}'),
                    IconButton(
                      onPressed: (page + 1) * 10 >= cells.length
                          ? null
                          : () => setState(() => page++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 12,
                  columns: [
                    const DataColumn(label: Text('#')),
                    for (final (j, c)
                        in (zh
                                ? ['动作', '组数', '次数', '公斤', '休息(秒)', '目标 RPE']
                                : PlanTable.columns)
                            .indexed)
                      DataColumn(
                        label: Text('${String.fromCharCode(65 + j)} · $c'),
                      ),
                  ],
                  rows: [
                    for (
                      var i = page * 10;
                      i < cells.length && i < (page + 1) * 10;
                      i++
                    )
                      DataRow(
                        cells: [
                          DataCell(Text('${i + 1}')),
                          for (var j = 0; j < 6; j++)
                            DataCell(
                              SizedBox(
                                width: j == 0 ? 140 : 74,
                                child: TextFormField(
                                  key: ValueKey('$revision:$i:$j'),
                                  initialValue: cells[i][j],
                                  textInputAction: TextInputAction.next,
                                  onChanged: (v) => change(
                                    () => cells[i][j] = v,
                                    redraw: false,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                  ),
                                  onEditingComplete: () =>
                                      FocusScope.of(context).nextFocus(),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => preview([PlanTable.columns, ...cells]),
                child: Text(zh ? '校验并预览表格' : 'Validate and preview grid'),
              ),
            ],
            if (error != null) Text(error!),
            for (final r in rows)
              ListTile(
                title: Text(r.name),
                subtitle: Text(
                  '${r.sets} × ${r.reps} · ${r.kg} kg · ${r.rest} s${r.rpe == null ? '' : ' · @${r.rpe}'}',
                ),
              ),
            if (rows.isNotEmpty)
              FilledButton(
                onPressed: () => Navigator.pop(context, rows),
                child: Text(
                  zh
                      ? '追加到当天草稿（${rows.length} 项）'
                      : 'Append to draft (${rows.length})',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
