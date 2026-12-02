import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../application/auth_provider.dart';
import '../../domain/models/workout_log.dart';

class PersonalReviewQueue extends ConsumerStatefulWidget {
  const PersonalReviewQueue({super.key, required this.logs, required this.zh});
  final List<WorkoutLog> logs;
  final bool zh;
  @override
  ConsumerState<PersonalReviewQueue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<PersonalReviewQueue> {
  late final String? owner;
  Set<String> seen = {};
  bool ready = false, writing = false;
  String filter = 'all';
  String get key => 'strength-review:${jsonEncode(owner)}';
  bool get live => mounted && ref.read(currentUserIdProvider) == owner;
  @override
  void initState() {
    super.initState();
    owner = ref.read(currentUserIdProvider);
    load();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (live) {
        setState(() {
          seen = (prefs.getStringList(key) ?? []).toSet();
          ready = true;
        });
      }
    } catch (_) {
      if (live) setState(() => ready = false);
    }
  }

  Future<void> mark(Iterable<String> ids) async {
    if (!live || writing) return;
    setState(() => writing = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!live) return;
      final merged = {...(prefs.getStringList(key) ?? []), ...ids}.toList();
      final keep = merged
          .skip(merged.length > 5000 ? merged.length - 5000 : 0)
          .toList();
      if (await prefs.setStringList(key, keep) && live) {
        setState(() => seen = keep.toSet());
      }
    } finally {
      if (live) setState(() => writing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zh = widget.zh;
    if (ref.watch(currentUserIdProvider) != owner) {
      return const SizedBox.shrink();
    }
    final rows = <(String, String, String, String)>[];
    for (final l in widget.logs) {
      for (final e in l.exercises) {
        for (final (i, s) in e.sets.indexed) {
          if (s.role == 'warmup') continue;
          final note = (s.note ?? '').trim();
          final different =
              s.isSkipped ||
              (s.isCompleted &&
                  (s.weight != s.targetWeight ||
                      s.completedReps != s.targetReps)) ||
              s.outcome != null ||
              s.technicalStandard == 'not-met';
          if (!different && note.isEmpty) continue;
          if (filter == 'note' && note.isEmpty ||
              filter == 'deviation' && !different) {
            continue;
          }
          final id = sha256
              .convert(
                utf8.encode(
                  jsonEncode([l.logId, e.exerciseId, s.id ?? i, s.toJson()]),
                ),
              )
              .toString();
          if (seen.contains(id)) continue;
          final date = MaterialLocalizations.of(
            context,
          ).formatCompactDate(l.completedAt.toLocal());
          rows.add((
            id,
            '$date · ${e.exerciseName} #${i + 1}',
            '${zh ? "计划" : "Target"} ${s.targetWeight} kg × ${s.targetReps}  →  ${s.isSkipped ? (zh ? "跳过" : "Skipped") : "${s.weight} kg × ${s.completedReps}"}',
            [
              if (s.outcome != null) s.outcome!,
              if (s.technicalStandard == 'not-met')
                zh ? '技术未达标' : 'Standard not met',
              if (note.isNotEmpty) note,
            ].join(' · '),
          ));
        }
      }
    }
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(zh ? '待复盘' : 'Review queue'),
      subtitle: Text('${rows.length} ${zh ? "组" : "sets"}'),
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final f in [
              ('all', zh ? '全部' : 'All'),
              ('deviation', zh ? '偏差' : 'Deviation'),
              ('note', zh ? '备注' : 'Notes'),
            ])
              ChoiceChip(
                label: Text(f.$2),
                selected: filter == f.$1,
                onSelected: (_) => setState(() => filter = f.$1),
              ),
          ],
        ),
        if (rows.isNotEmpty)
          TextButton(
            onPressed: ready && !writing
                ? () => mark(rows.map((r) => r.$1))
                : null,
            child: Text(zh ? '当前筛选全部标为已读' : 'Mark this selection reviewed'),
          ),
        for (final r in rows.take(50))
          ListTile(
            title: Text(r.$2),
            subtitle: Text([r.$3, if (r.$4.isNotEmpty) r.$4].join('\n')),
            trailing: IconButton(
              tooltip: zh ? '标为已读' : 'Mark reviewed',
              onPressed: ready && !writing ? () => mark([r.$1]) : null,
              icon: const Icon(Icons.check),
            ),
          ),
        if (rows.length > 50)
          Text(
            zh
                ? '先显示前 50 组；标记后显示下一批。'
                : 'Showing the first 50; reviewed sets make room for the next.',
          ),
      ],
    );
  }
}
