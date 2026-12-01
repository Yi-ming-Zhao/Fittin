import '../widgets/personal_review_queue.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../application/auth_provider.dart';
import '../../application/user_content_provider.dart';
import '../../application/exercise_library_provider.dart';
import '../../application/advanced_analytics_provider.dart';
import '../../application/sync_refresh_provider.dart';
import '../../data/local/local_workout_log_repository.dart';
import '../../domain/models/workout_log.dart';
import '../../domain/strength_review_period.dart';
import '../localization/app_strings.dart';
import 'workout_record_detail_screen.dart';

final _logs = FutureProvider.autoDispose<List<WorkoutLog>>((ref) {
  ref.watch(syncRefreshProvider);
  return ref.watch(localWorkoutLogRepositoryProvider).fetchAllWorkoutLogs();
});
DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

class PersonalReviewScreen extends ConsumerStatefulWidget {
  const PersonalReviewScreen({super.key});
  @override
  ConsumerState<PersonalReviewScreen> createState() => _ReviewState();
}

class _ReviewState extends ConsumerState<PersonalReviewScreen> {
  DateTime ending = _day(DateTime.now());
  DateTime? comparisonEnd;
  int days = 7;
  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context, ref);
    final zh = strings.isChinese;
    final history = ref.watch(_logs);
    final library = ref.watch(exerciseLibraryProvider);
    final catalog = ref.watch(exerciseCatalogProvider);
    final period = StrengthReviewPeriod(ending, days);
    final other =
        comparisonEnd == null || !comparisonEnd!.isBefore(period.start)
        ? period.previous
        : StrengthReviewPeriod(comparisonEnd!, days);
    String date(DateTime t) =>
        MaterialLocalizations.of(context).formatCompactDate(t);
    return Scaffold(
      appBar: AppBar(title: Text(zh ? '个人训练复盘' : 'Personal training review')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            Center(child: Text(zh ? '无法读取训练记录' : 'Could not read history')),
        data: (all) {
          final now = all.where((l) => period.contains(l.completedAt)).toList(),
              prev = all.where((l) => other.contains(l.completedAt)).toList();
          final current = StrengthReviewMeasures(now),
              earlier = StrengthReviewMeasures(prev);
          void details(String title, Iterable<ReviewSet> selected) {
            final rows = selected.toList();
            showModalBottomSheet<void>(
              context: context,
              useSafeArea: true,
              isScrollControlled: true,
              builder: (ctx) => DraggableScrollableSheet(
                expand: false,
                initialChildSize: .65,
                builder: (_, scroll) => ListView.builder(
                  controller: scroll,
                  itemCount: rows.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return ListTile(
                        title: Text(title),
                        subtitle: Text('${rows.length} ${zh ? "组" : "sets"}'),
                      );
                    }
                    final r = rows[i - 1];
                    return ListTile(
                      title: Text('${r.exercise.exerciseName} · #${r.number}'),
                      subtitle: Text(
                        '${date(r.workout.completedAt.toLocal())} · ${r.set.weight} kg × ${r.set.completedReps}',
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WorkoutRecordDetailScreen(
                              date: r.workout.completedAt,
                              logs: [r.workout],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            );
          }

          final load = library.valueOrNull == null
              ? null
              : aggregateMuscleLoad(
                  logs: now,
                  includeSources: true,
                  exerciseLibrary: library.requireValue,
                  catalog: catalog.valueOrNull ?? [],
                );
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final size in [7, 28, 84])
                    ChoiceChip(
                      label: Text('$size ${zh ? '天' : 'days'}'),
                      selected: days == size,
                      onSelected: (_) => setState(() => days = size),
                    ),
                  ActionChip(
                    label: Text('${zh ? "截至" : "Through"} ${date(ending)}'),
                    avatar: const Icon(Icons.event, size: 18),
                    onPressed: () async {
                      final t = await showDatePicker(
                        context: context,
                        initialDate: ending,
                        firstDate: DateTime(1970),
                        lastDate: DateTime.now(),
                      );
                      if (t != null && mounted) {
                        setState(() {
                          ending = t;
                          comparisonEnd = null;
                        });
                      }
                    },
                  ),
                ],
              ),
              Text(
                '${date(period.start)} — ${date(period.end)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.compare_arrows),
                    label: Text(
                      '${zh ? "对照" : "Compare"}: ${date(other.start)} — ${date(other.end)}',
                    ),
                    onPressed: () async {
                      final last = calendarShift(period.start, -1);
                      if (last.isBefore(DateTime(1970))) return;
                      final day = await showDatePicker(
                        context: context,
                        helpText: zh
                            ? '对照阶段的结束日'
                            : 'Last day of comparison phase',
                        initialDate: other.end,
                        firstDate: DateTime(1970),
                        lastDate: last,
                      );
                      if (mounted && day != null) {
                        setState(() => comparisonEnd = day);
                      }
                    },
                  ),
                  if (comparisonEnd != null)
                    IconButton(
                      tooltip: zh ? '恢复相邻周期' : 'Use previous period',
                      onPressed: () => setState(() => comparisonEnd = null),
                      icon: const Icon(Icons.undo),
                    ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 20,
                  columns: [
                    DataColumn(label: Text(zh ? '指标' : 'Measure')),
                    DataColumn(label: Text(zh ? '本期' : 'Period')),
                    DataColumn(label: Text(zh ? '前一期' : 'Previous')),
                  ],
                  rows: [
                    for (final r in [
                      (
                        zh ? '正式组' : 'Work sets',
                        '${current.sources.length}',
                        '${earlier.sources.length}',
                        current.sources,
                        earlier.sources,
                      ),
                      (
                        zh ? '容量 kg' : 'Volume kg',
                        current.volume.toStringAsFixed(0),
                        earlier.volume.toStringAsFixed(0),
                        current.sources,
                        earlier.sources,
                      ),
                      (
                        zh ? '高用力组' : 'Hard sets',
                        current.rated.isEmpty
                            ? '—'
                            : '${current.hardSets.length}',
                        earlier.rated.isEmpty
                            ? '—'
                            : '${earlier.hardSets.length}',
                        current.hardSets,
                        earlier.hardSets,
                      ),
                      (
                        zh ? '已自评 / 正式组' : 'Rated / work sets',
                        '${current.rated.length}/${current.sources.length}',
                        '${earlier.rated.length}/${earlier.sources.length}',
                        current.rated,
                        earlier.rated,
                      ),
                    ])
                      DataRow(
                        cells: [
                          DataCell(Text(r.$1)),
                          DataCell(
                            Text(r.$2),
                            onTap: () => details(r.$1, r.$4),
                          ),
                          DataCell(
                            Text(r.$3),
                            onTap: () => details(r.$1, r.$5),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Text(
                zh
                    ? '高用力组：自报 RPE ≥ 8 或余力 ≤ 2；没有自评时不推算。'
                    : 'Hard sets: reported RPE ≥ 8 or RIR ≤ 2. Unrated sets are not estimated.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              PersonalReviewQueue(
                key: ValueKey(ref.watch(currentUserIdProvider)),
                logs: now,
                zh: zh,
              ),
              if (load != null)
                for (final m in load.loads)
                  ExpansionTile(
                    title: Text(strings.muscleName(m.muscle)),
                    subtitle: Text(
                      '${m.weightedCompletedSets.toStringAsFixed(1)} · ${m.contributingCompletedSets} ${zh ? '贡献组' : 'contributing sets'}',
                    ),
                    children: [
                      for (final source in m.sources)
                        ListTile(
                          title: Text(
                            '${source.exercise.exerciseName} · ${zh ? '第' : '#'}${source.index + 1}${zh ? '组' : ''}',
                          ),
                          subtitle: Text(
                            '${date(source.log.completedAt.toLocal())} · ${source.exercise.sets[source.index].weight} kg × ${source.exercise.sets[source.index].completedReps} · ${zh ? '贡献' : 'share'} ${source.share}',
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WorkoutRecordDetailScreen(
                                date: source.log.completedAt,
                                logs: [source.log],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              if (load != null && load.unclassifiedSets > 0)
                Text(
                  '${zh ? '未归类' : 'Unclassified'}: ${load.unclassifiedSets}',
                ),
              const Divider(),
              Text(
                zh ? '训练来源' : 'Source workouts',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (now.isEmpty)
                Text(zh ? '这段时间没有训练日志' : 'No logged workouts in this period'),
              for (final l in now)
                ListTile(
                  title: Text(l.workoutName),
                  subtitle: Text(
                    '${date(l.completedAt.toLocal())} · ${l.performedSets.length} ${zh ? '组' : 'sets'}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WorkoutRecordDetailScreen(
                        date: l.completedAt,
                        logs: [l],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class PrivateCheckIn extends ConsumerStatefulWidget {
  const PrivateCheckIn({super.key});
  @override
  ConsumerState<PrivateCheckIn> createState() => _CheckState();
}

class _CheckState extends ConsumerState<PrivateCheckIn> {
  final store = const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  DateTime day = _day(DateTime.now());
  int epoch = 0;
  bool busy = true;
  String? error;
  Map<String, dynamic> values = {};
  late final String? owner;
  String get key =>
      'training-check-in:${base64Url.encode(utf8.encode(jsonEncode([owner, day.toIso8601String().split('T').first])))}';
  bool get live => mounted && ref.read(currentUserIdProvider) == owner;
  @override
  void initState() {
    super.initState();
    owner = ref.read(currentUserIdProvider);
    load();
  }

  Future<void> load() async {
    final ticket = ++epoch;
    setState(() => busy = true);
    try {
      final text = await store.read(key: key);
      if (live && ticket == epoch) {
        setState(() {
          values = text == null
              ? {}
              : Map<String, dynamic>.from(jsonDecode(text));
          error = null;
        });
      }
    } catch (_) {
      if (live && ticket == epoch) setState(() => error = 'read');
    } finally {
      if (live && ticket == epoch) setState(() => busy = false);
    }
  }

  Future<void> persist(Map<String, dynamic> next) async {
    if (!live || busy) return;
    setState(() => busy = true);
    try {
      if (next.isEmpty) {
        await store.delete(key: key);
      } else {
        await store.write(key: key, value: jsonEncode(next));
      }
      if (live) {
        setState(() {
          values = next;
          error = null;
        });
      }
    } catch (_) {
      if (live) setState(() => error = 'save');
    } finally {
      if (live) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zh = AppStrings.of(context, ref).isChinese;
    if (ref.watch(currentUserIdProvider) != owner) {
      return const SizedBox.shrink();
    }
    return Scaffold(
      appBar: AppBar(title: Text(zh ? '个人身体日记' : 'Private check-in')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            zh
                ? '自愿填写 · 仅在此设备保存，不同步、不发送给 AI。'
                : 'Optional · stored only on this device, never synced or sent to AI.',
          ),
          TextButton.icon(
            icon: const Icon(Icons.event),
            label: Text(
              MaterialLocalizations.of(context).formatCompactDate(day),
            ),
            onPressed: busy
                ? null
                : () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: day,
                      firstDate: DateTime(1970),
                      lastDate: DateTime.now(),
                    );
                    if (d != null && live) {
                      day = d;
                      await load();
                    }
                  },
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            TextButton(
              onPressed: load,
              child: Text(
                zh ? '本机安全存储暂不可用，点此重试' : 'Private storage unavailable. Retry',
              ),
            ),
          if (error != 'read') ...[
            for (final item in [
              ('sleep', zh ? '睡眠质量' : 'Sleep quality'),
              ('energy', zh ? '精力' : 'Energy'),
              ('recovery', zh ? '恢复感受' : 'Perceived recovery'),
            ]) ...[
              Text(item.$2, style: Theme.of(context).textTheme.titleMedium),
              Wrap(
                spacing: 6,
                children: [
                  for (var n = 1; n <= 5; n++)
                    ChoiceChip(
                      label: Text('$n'),
                      selected: values[item.$1] == n,
                      onSelected: busy
                          ? null
                          : (v) {
                              final next = {...values};
                              if (v) {
                                next[item.$1] = n;
                              } else {
                                next.remove(item.$1);
                              }
                              persist(next);
                            },
                    ),
                ],
              ),
            ],
            Text(zh ? '不适程度（可不填）' : 'Discomfort (optional)'),
            Wrap(
              spacing: 4,
              children: [
                for (var n = 0; n <= 10; n++)
                  ChoiceChip(
                    label: Text('$n'),
                    selected: values['pain'] == n,
                    onSelected: busy
                        ? null
                        : (v) {
                            final next = {...values};
                            if (v) {
                              next['pain'] = n;
                            } else {
                              next.remove('pain');
                            }
                            persist(next);
                          },
                  ),
              ],
            ),
            if (values.containsKey('pain'))
              Wrap(
                spacing: 6,
                children: [
                  for (final area in [
                    ('shoulder', zh ? '肩' : 'Shoulder'),
                    ('back', zh ? '背' : 'Back'),
                    ('elbow', zh ? '肘' : 'Elbow'),
                    ('hip', zh ? '髋' : 'Hip'),
                    ('knee', zh ? '膝' : 'Knee'),
                    ('other', zh ? '其他' : 'Other'),
                  ])
                    ChoiceChip(
                      label: Text(area.$2),
                      selected: values['region'] == area.$1,
                      onSelected: busy
                          ? null
                          : (v) => persist({
                              ...values,
                              'region': v ? area.$1 : null,
                            }),
                    ),
                ],
              ),
            if (values.isNotEmpty)
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final yes = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(zh ? '清除当天日记？' : 'Clear this day?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(zh ? '取消' : 'Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(zh ? '清除' : 'Clear'),
                              ),
                            ],
                          ),
                        );
                        if (yes == true) await persist({});
                      },
                child: Text(zh ? '清除当天记录' : 'Clear this day'),
              ),
          ],
        ],
      ),
    );
  }
}
