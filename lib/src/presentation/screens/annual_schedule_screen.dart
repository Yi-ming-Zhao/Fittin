import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../application/active_session_provider.dart';
import '../../application/auth_provider.dart';
import '../../application/sync_refresh_provider.dart';
import '../../data/database_repository.dart';
import '../../domain/annual_schedule.dart';
import '../../domain/models/training_plan.dart';

class AnnualScheduleScreen extends ConsumerStatefulWidget {
  const AnnualScheduleScreen(this.instance, this.plan, this.zh, {super.key});
  final StoredTrainingInstance instance;
  final PlanTemplate plan;
  final bool zh;
  @override
  ConsumerState<AnnualScheduleScreen> createState() => _AnnualState();
}

class _AnnualState extends ConsumerState<AnnualScheduleScreen> {
  late var source = widget.instance;
  late AnnualSchedule schedule;
  bool unreadable = false;
  void readCalendar() {
    try {
      schedule = AnnualSchedule.read(source.engineState);
      unreadable = false;
    } on FormatException {
      unreadable = true;
    } on TypeError {
      unreadable = true;
    }
  }

  @override
  void initState() {
    super.initState();
    readCalendar();
  }

  bool busy = false;
  String t(String zh, String en) => widget.zh ? zh : en;
  bool get valid =>
      mounted && ref.read(currentUserIdProvider) == source.ownerUserId;
  Future<DateTime?> pick(DateTime initial) {
    final now = DateTime.now(), floor = DateUtils.dateOnly(now);
    return showDatePicker(
      context: context,
      initialDate: initial.isBefore(floor) ? floor : initial,
      firstDate: floor,
      lastDate: DateTime(now.year + 100, 12, 31),
    );
  }

  void tell(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> change(
    AnnualPhase? selected, {
    bool end = false,
    bool recovery = false,
  }) async {
    if (busy || !valid) return;
    setState(() => busy = true);
    try {
      final day = await pick(
        (end ? selected?.lastDay : selected?.start) ?? DateTime.now(),
      );
      if (day == null || !mounted || !valid) return;
      late AnnualSchedule next;
      if (recovery) {
        next = schedule.insertRecovery(
          day,
          DateTime.now(),
          id: const Uuid().v4(),
          name: t('恢复周', 'Recovery week'),
        );
      } else if (selected != null) {
        if (civil(day) == (end ? selected.lastDay : selected.start)) return;
        next = end
            ? schedule.moveEnd(selected.id, day, DateTime.now())
            : schedule.reschedule(selected.id, day, DateTime.now());
      } else {
        var name = '', gap = '2', cycles = '1', include = true;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
              title: Text(t('新增阶段', 'New phase')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      maxLength: 80,
                      onChanged: (s) => update(() => name = s.trim()),
                      decoration: InputDecoration(
                        labelText: t('阶段名称', 'Phase name'),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        t('排入本计划的训练日', 'Schedule this plan’s workouts'),
                      ),
                      value: include,
                      onChanged: (v) => update(() => include = v),
                    ),
                    if (include) ...[
                      TextFormField(
                        initialValue: gap,
                        keyboardType: TextInputType.number,
                        onChanged: (s) => update(() => gap = s),
                        decoration: InputDecoration(
                          labelText: t('每隔几天练一次', 'Days between sessions'),
                        ),
                      ),
                      TextFormField(
                        initialValue: cycles,
                        keyboardType: TextInputType.number,
                        onChanged: (s) => update(() => cycles = s),
                        decoration: InputDecoration(
                          labelText: t('重复几个小周期', 'Number of cycles'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(t('取消', 'Cancel')),
                ),
                FilledButton(
                  onPressed:
                      name.isEmpty ||
                          include &&
                              (!(int.tryParse(gap) ?? 0).inRange(1, 90) ||
                                  !(int.tryParse(cycles) ?? 0).inRange(1, 52))
                      ? null
                      : () => Navigator.pop(ctx, true),
                  child: Text(t('预览', 'Preview')),
                ),
              ],
            ),
          ),
        );
        if (ok != true || !valid) return;
        final workouts = widget.plan.workouts;
        final phase = AnnualPhase(const Uuid().v4(), name, day, [
          if (include)
            for (var i = 0; i < int.parse(cycles) * workouts.length; i++)
              AnnualSlot(
                const Uuid().v4(),
                workouts[i % workouts.length].id,
                workouts[i % workouts.length].name,
                civil(day).add(Duration(days: i * int.parse(gap))),
              ),
        ]);
        next = schedule.add(phase);
      }
      final oldDates = {
        for (final p in schedule.phases) p.id: p.start,
        for (final p in schedule.phases) 'end:${p.id}': p.lastDay,
        for (final p in schedule.phases)
          for (final s in p.slots) s.id: s.day,
      };
      final lines = [
        for (final p in next.phases) ...[
          if (oldDates[p.id] != p.start) _line(p.name, oldDates[p.id], p.start),
          if (oldDates['end:${p.id}'] != p.lastDay)
            _line(
              '${p.name} · ${t("结束", "End")}',
              oldDates['end:${p.id}'],
              p.lastDay,
            ),
          for (final s in p.slots)
            if (oldDates[s.id] != s.day) _line(s.name, oldDates[s.id], s.day),
        ],
      ];
      if (!mounted) return;
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('确认日历变更', 'Review calendar changes')),
          content: SizedBox(
            width: 400,
            height: 280,
            child: ListView.builder(
              itemCount: lines.length,
              itemBuilder: (_, i) =>
                  ListTile(dense: true, title: Text(lines[i])),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t('取消', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('保存', 'Save')),
            ),
          ],
        ),
      );
      if (yes != true || !valid) return;
      final repo = ref.read(databaseRepositoryProvider);
      try {
        final saved = await repo.trainingTransaction(
          () => repo.updateInstanceEngineState(
            instanceId: source.instanceId,
            ownerUserId: source.ownerUserId,
            expectedVersion: source.version,
            engineState: {...source.engineState, annualScheduleKey: next.json},
          ),
        );
        if (!valid) return;
        ref.read(syncRefreshProvider.notifier).state++;
        setState(() {
          source = saved;
          schedule = next;
        });
      } on StateError {
        final fresh = await repo.fetchInstance(source.instanceId);
        if (!mounted || !valid) return;
        if (fresh == null ||
            fresh.ownerUserId != source.ownerUserId ||
            fresh.deletedAt != null) {
          Navigator.pop(context);
          return;
        }
        setState(() {
          source = fresh;
          readCalendar();
        });
        tell(
          t(
            '计划已更改；未写入，请按最新日期重新预览。',
            'Plan changed. Nothing saved; preview again.',
          ),
        );
      }
    } on FormatException {
      tell(
        t(
          '日期与已有阶段或训练日重叠，未更改日历。',
          'Dates overlap another phase or session. Calendar unchanged.',
        ),
      );
    } catch (_) {
      tell(t('未能保存日历，请重试。', 'Could not save the calendar. Please retry.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _line(String label, DateTime? before, DateTime after) =>
      '$label\n${before == null ? '' : '${ymd(before)} → '}${ymd(after)}';
  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentUserIdProvider) != source.ownerUserId) {
      return const Scaffold();
    }
    if (unreadable) {
      return Scaffold(
        appBar: AppBar(title: Text(t('年度阶段', 'Annual phases'))),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            t(
              '这份日历的格式无法识别。原数据已保留；请更新应用或检查同步后重新打开。',
              'This calendar cannot be read. Its stored data was preserved. Update the app or check sync, then reopen.',
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(t('年度阶段', 'Annual phases'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              t(
                '移动阶段会同步移动后续阶段与计划日期，不改变已记录训练或当前组。',
                'Moving a phase shifts later dates. Completed workouts and the current set stay unchanged.',
              ),
            ),
            for (final p in schedule.phases)
              ExpansionTile(
                title: Text(p.name),
                subtitle: Text('${ymd(p.start)} — ${ymd(p.lastDay)}'),
                children: [
                  for (final s in p.slots)
                    ListTile(title: Text(s.name), trailing: Text(ymd(s.day))),
                  if (!p.start.isBefore(civil(DateTime.now())))
                    TextButton(
                      onPressed: busy ? null : () => change(p),
                      child: Text(t('更改开始日期', 'Move start date')),
                    ),
                  if (!p.lastDay.isBefore(civil(DateTime.now())))
                    TextButton(
                      onPressed: busy ? null : () => change(p, end: true),
                      child: Text(t('按结束日或测试日改期', 'Move end or test day')),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: busy ? null : () => change(null),
              icon: const Icon(Icons.add),
              label: Text(t('添加阶段', 'Add phase')),
            ),
            TextButton(
              onPressed: busy ? null : () => change(null, recovery: true),
              child: Text(t('插入一周恢复', 'Insert a recovery week')),
            ),
          ],
        ),
      ),
    );
  }
}

extension on int {
  bool inRange(int min, int max) => this >= min && this <= max;
}
