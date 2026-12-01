import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/active_session_provider.dart';
import '../../application/auth_provider.dart';
import '../../application/exercise_library_provider.dart';
import '../../application/sync_refresh_provider.dart';
import '../../domain/history_table.dart';
import '../../domain/models/custom_exercise.dart';
import '../../domain/models/user_content.dart';
import '../../domain/models/workout_log.dart';
import '../../domain/plan_table.dart';
import '../../domain/personal_training_file.dart';

class HistoryTableImport extends ConsumerStatefulWidget {
  const HistoryTableImport(this.zh, {super.key});
  final bool zh;
  @override
  ConsumerState<HistoryTableImport> createState() => _ImportState();
}

class _ImportState extends ConsumerState<HistoryTableImport> {
  final sheets = <HistorySheet>[],
      skipped = <int>{},
      maps = <int, Map<String, int>>{},
      orders = <int, String>{},
      units = <int, String>{};
  bool busy = false;
  String? error;
  late final owner = ref.read(currentUserIdProvider);
  String t(String z, String e) => widget.zh ? z : e;
  bool get valid => mounted && ref.read(currentUserIdProvider) == owner;
  Future<void> files() async {
    final list = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'CSV / TSV / XLSX',
          extensions: ['csv', 'tsv', 'xlsx'],
          mimeTypes: [
            'text/csv',
            'text/tab-separated-values',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ],
          uniformTypeIdentifiers: [
            'public.comma-separated-values-text',
            'public.tab-separated-values-text',
            'org.openxmlformats.spreadsheetml.sheet',
          ],
        ),
      ],
    );
    if (!valid || list.isEmpty) return;
    final next = <HistorySheet>[];
    var bytes = 0, rows = 0;
    void add(HistorySheet sheet) {
      rows += sheet.rows.length;
      if (rows > 100000 || next.length >= 128) {
        throw const FormatException('100,000 rows / 128 sheets');
      }
      next.add(sheet);
    }

    for (final file in list) {
      bytes += await file.length();
      if (bytes > 16 * 1024 * 1024) throw const FormatException('16 MiB');
      final data = await file.readAsBytes();
      if (file.name.toLowerCase().endsWith('.xlsx')) {
        final book = PlanTable.workbook(data);
        for (final (i, name) in book.names.indexed) {
          add((
            name: '${file.name} · $name',
            rows: book.rows(i),
            uses1904: book.uses1904,
          ));
        }
      } else {
        add((
          name: file.name,
          rows: PlanTable.text(
            utf8.decode(data),
            maxCharacters: 16 * 1024 * 1024,
          ),
          uses1904: false,
        ));
      }
    }
    if (valid) {
      setState(() {
        sheets
          ..clear()
          ..addAll(next);
        skipped.clear();
        maps.clear();
        orders.clear();
        units.clear();
      });
    }
  }

  Future<void> preview() async {
    final result = HistoryTable(),
        repo = ref.read(databaseRepositoryProvider),
        lib = await ref.read(exerciseLibraryProvider.future);
    if (!valid) return;
    final custom = <String, String>{};
    for (final doc in await repo.fetchUserContents(
      UserContentKind.customExercise,
      ownerUserId: owner,
    )) {
      final d = CustomExerciseDefinition.fromJson(doc.payload);
      for (final k in [d.id, d.nameEn, d.nameZhCn]) {
        custom[HistoryTable.key(k)] = d.id;
      }
    }
    for (final (i, s) in sheets.indexed) {
      if (!skipped.contains(i)) {
        result.parse(
          s,
          order: orders[i] ?? 'auto',
          defaultUnit: units[i] ?? '',
          mapping: maps[i] ?? {},
          resolve: (n, id) =>
              custom[HistoryTable.key(id)] ??
              custom[HistoryTable.key(n)] ??
              lib.findKnown(exerciseId: id, name: n)?.id,
        );
      }
    }
    if (!valid) return;
    if (result.issues.isNotEmpty) {
      setState(
        () => error = [
          t(
            '未写入。请修正源表、调整列或排除工作表。',
            'Nothing written. Fix the source, map columns or exclude a sheet.',
          ),
          ...result.issues.take(20).map((e) {
            final table = sheets.firstWhere((s) => s.name == e.sheet).rows;
            final cells = e.row > 0 && e.row <= table.length
                ? table[e.row - 1].join(' · ')
                : '';
            return '${e.sheet} · ${e.row}: ${e.reason}\n${cells.length > 180 ? cells.substring(0, 180) : cells}';
          }),
          'Σ ${result.issues.length}',
        ].join('\n'),
      );
      return;
    }
    final adds = <WorkoutLog>[],
        collisions = <String>[],
        origins = <String, String>{};
    var duplicates = 0;
    for (final log in result.logs.values) {
      final copy = PersonalTrainingFile.detached(log, owner);
      final existing = await repo.fetchWorkoutLogById(
        copy.logId,
        ownerUserId: owner,
      );
      if (existing == copy) {
        duplicates++;
        continue;
      }
      final original = result.originalIds[log.logId];
      if (original != null) origins[copy.logId] = original;
      if (await repo.workoutLogIdReserved(copy.logId) ||
          original != null && await repo.workoutLogIdReserved(original)) {
        collisions.add(
          '${log.completedAt.toIso8601String()} · ${log.workoutName}',
        );
        continue;
      }
      adds.add(copy);
    }
    if (!valid) return;
    final lines = [
      t(
        '新增 ${adds.length} 堂；相同 $duplicates 堂；保留原记录 ${collisions.length} 堂。',
        '${adds.length} new; $duplicates identical; ${collisions.length} existing records preserved.',
      ),
      if (result.unknownNames.isNotEmpty)
        t('未匹配的动作保留原名：', 'Unmapped names retained: ') +
            result.unknownNames.take(12).join('、'),
      ...collisions.map((s) => '≠ $s'),
      for (final l in adds)
        '${l.completedAt.toIso8601String().split("T").first} · ${l.workoutName}\n${l.exercises.map((e) => "${e.exerciseName} × ${e.sets.length}").join(" · ")}',
    ];
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('历史导入对账', 'Reconcile history')),
        content: SizedBox(
          width: 440,
          height: 300,
          child: ListView.builder(
            itemCount: lines.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(lines[i]),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(t('返回', 'Back')),
          ),
          FilledButton(
            onPressed: adds.isEmpty ? null : () => Navigator.pop(c, true),
            child: Text(t('仅导入新增训练', 'Import new workouts')),
          ),
        ],
      ),
    );
    if (ok != true || !valid) return;
    await repo.trainingTransaction(() async {
      for (final l in adds) {
        if (!valid || await repo.workoutLogIdReserved(l.logId)) {
          throw StateError('Data changed / 数据已变化，请重新对账');
        }
        final orig = origins[l.logId];
        if (orig != null && await repo.workoutLogIdReserved(orig)) {
          throw StateError('Data changed / 请重新对账');
        }
        await repo.logWorkout(l, ownerUserId: owner);
      }
      if (!valid) throw StateError('Account changed');
    });
    if (!valid) return;
    if (!mounted) return;
    ref.read(syncRefreshProvider.notifier).state++;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          t(
            '已导入 ${adds.length} 堂，当前计划未改变。',
            'Imported ${adds.length} workouts. Current plan unchanged.',
          ),
        ),
      ),
    );
    Navigator.pop(context);
  }

  Future<void> pasted() async {
    var raw = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('粘贴含表头的单元格', 'Paste cells with column names')),
        content: TextField(
          minLines: 3,
          maxLines: 8,
          onChanged: (s) => raw = s,
          decoration: const InputDecoration(
            hintText: 'date   exercise   reps   kg',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(t('取消', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(t('加入对账', 'Add table')),
          ),
        ],
      ),
    );
    if (ok != true || !valid || raw.trim().isEmpty) return;
    final rows = PlanTable.text(raw, maxCharacters: 1000000);
    if (sheets.length >= 128 ||
        rows.length + sheets.fold<int>(0, (n, s) => n + s.rows.length) >
            100000) {
      throw const FormatException('100,000 rows / 128 sheets');
    }
    setState(
      () => sheets.add((
        name: '${t('粘贴表', 'Pasted sheet')} ${sheets.length + 1}',
        rows: rows,
        uses1904: false,
      )),
    );
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (valid) {
        setState(
          () => error = e is FormatException
              ? e.message
              : t(
                  '未完成，请重新选择文件或对账。',
                  'Not completed. Select files or preview again.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentUserIdProvider) != owner) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: Text(t('导入历史表格', 'Import history tables'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : () => run(files),
              icon: const Icon(Icons.folder_open),
              label: Text(t('选择 CSV、TSV 或 Excel', 'Choose CSV, TSV or Excel')),
            ),
            TextButton.icon(
              onPressed: busy ? null : () => run(pasted),
              icon: const Icon(Icons.content_paste),
              label: Text(
                t('从 Excel 或 Sheets 粘贴', 'Paste from Excel or Sheets'),
              ),
            ),
            for (final (i, s) in sheets.indexed)
              ExpansionTile(
                title: Text(s.name),
                subtitle: Text(
                  '${s.rows.isEmpty ? 0 : s.rows.length - 1} ${t("行", "rows")}',
                ),
                leading: Checkbox(
                  value: !skipped.contains(i),
                  onChanged: busy
                      ? null
                      : (v) => setState(
                          () => v == false ? skipped.add(i) : skipped.remove(i),
                        ),
                ),
                children: [
                  if (s.rows.isNotEmpty) ...[
                    for (final k in [
                      'date',
                      'session',
                      'exercise',
                      'weight',
                      'reps',
                      'unit',
                      'sets',
                      'set',
                      'rpe',
                      'note',
                    ])
                      DropdownButtonFormField<int>(
                        key: ValueKey((s.name, i, k, maps[i]?[k])),
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: t(
                            const {
                              'date': '日期',
                              'session': '场次',
                              'exercise': '动作',
                              'weight': '重量',
                              'reps': '次数',
                              'unit': '单位',
                              'sets': '组数',
                              'set': '组序',
                              'rpe': '用力程度',
                              'note': '备注',
                            }[k]!,
                            k,
                          ),
                        ),
                        initialValue:
                            maps[i]?[k] ??
                            s.rows.first.indexWhere(
                              (v) => HistoryTable.aliases[k]!.contains(
                                HistoryTable.header(v),
                              ),
                            ),
                        items: [
                          DropdownMenuItem(
                            value: -1,
                            child: Text(t('无', 'None')),
                          ),
                          for (final (j, v) in s.rows.first.indexed)
                            DropdownMenuItem(
                              value: j,
                              child: Text(
                                '${j + 1} · $v',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: busy
                            ? null
                            : (v) => setState(() => (maps[i] ??= {})[k] = v!),
                      ),
                    DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: t('短日期格式', 'Short date order'),
                      ),
                      initialValue: orders[i] ?? 'auto',
                      items: [
                        for (final p in [
                          ('auto', 'ISO / Excel'),
                          ('mdy', 'MM/DD/YYYY'),
                          ('dmy', 'DD/MM/YYYY'),
                        ])
                          DropdownMenuItem(value: p.$1, child: Text(p.$2)),
                      ],
                      onChanged: busy
                          ? null
                          : (v) => setState(() => orders[i] = v!),
                    ),
                    DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: t('无单位时使用', 'For unlabelled weights'),
                      ),
                      initialValue: units[i] ?? '',
                      items: [
                        for (final p in [
                          ('', t('要求指定', 'Require unit')),
                          ('kg', 'kg'),
                          ('lbs', 'lb'),
                        ])
                          DropdownMenuItem(value: p.$1, child: Text(p.$2)),
                      ],
                      onChanged: busy
                          ? null
                          : (v) => setState(() => units[i] = v!),
                    ),
                  ],
                ],
              ),
            if (error != null) SelectableText(error!),
            if (sheets.length > skipped.length)
              FilledButton(
                onPressed: busy ? null : () => run(preview),
                child: Text(t('预览与对账', 'Preview and reconcile')),
              ),
          ],
        ),
      ),
    );
  }
}
