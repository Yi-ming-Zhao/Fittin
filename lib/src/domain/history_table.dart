import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'models/training_plan.dart';
import 'models/workout_log.dart';
import 'weight_tools.dart';

typedef HistorySheet = ({String name, List<List<String>> rows, bool uses1904});
typedef HistoryIssue = ({String sheet, int row, String reason});

class HistoryTable {
  static const aliases = <String, List<String>>{
    'date': ['date', 'datetime', 'completed_at', '日期', '时间', '训练日期'],
    'session': ['session', 'workout', 'workout_name', '训练日', '场次', '训练名称'],
    'log_id': ['log_id', 'session_id', '训练编号'],
    'exercise': ['exercise', 'exercise_name', '动作', '动作名称'],
    'reps': ['actual_reps', 'reps', '次数', '实际次数'],
    'weight': ['actual_kg', 'kg', 'lb', 'lbs', 'weight', '重量', '公斤', '磅'],
    'unit': ['unit', '单位'],
    'sets': ['sets', '组数'],
    'set': ['set', '组序', '第几组'],
    'rpe': ['reported_rpe', 'rpe', '用力程度'],
    'note': ['note', 'notes', '备注'],
    'status': ['status', '状态'],
    'role': ['role', '组型'],
  };
  static String key(String s) =>
      s.replaceAll('\uFEFF', '').trim().toLowerCase();

  /// Normalise only full, explicit mass headers. A target or a machine
  /// setting containing "kg" is never guessed to be an actual set load.
  static String header(String raw) {
    final s = key(raw);
    final match = RegExp(
      r'^(?:实际重量|实做重量|重量|actual weight|weight|load)\s*[_:(（\[]?\s*(kg|kgs|公斤|千克|lb|lbs|磅)\s*[)）\]]?$',
    ).firstMatch(s);
    if (match == null) return s == '千克' ? 'kg' : s;
    return {'lb', 'lbs', '磅'}.contains(match[1]) ? 'lb' : 'kg';
  }

  static String hash(Object o) =>
      sha256.convert(utf8.encode(jsonEncode(o))).toString();
  static DateTime date(
    String raw, {
    required bool uses1904,
    required String order,
  }) {
    final serial = double.tryParse(raw);
    if (serial != null && serial.isFinite && serial >= 1 && serial < 100000) {
      if (!uses1904 && serial.floor() == 60) {
        throw const FormatException('Excel date');
      }
      final t = DateTime.utc(
        uses1904 ? 1904 : 1899,
        uses1904 ? 1 : 12,
        uses1904 ? 1 : (serial < 60 ? 31 : 30),
      ).add(Duration(milliseconds: (serial * 86400000).round()));
      return DateTime(
        t.year,
        t.month,
        t.day,
        t.hour,
        t.minute,
        t.second,
        t.millisecond,
      );
    }
    final ymd = RegExp(
      r'^(\d{4})[-/.年](\d{1,2})[-/.月](\d{1,2})日?(.*)$',
    ).firstMatch(raw);
    final dmy = RegExp(
      r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})(.*)$',
    ).firstMatch(raw);
    if (ymd == null && (dmy == null || order == 'auto')) {
      throw const FormatException('date / 日期格式');
    }
    final parts = ymd ?? dmy!;
    int n(int i) => int.parse(parts[i]!);
    final y = ymd != null ? n(1) : n(3),
        m = ymd != null ? n(2) : n(order == 'mdy' ? 1 : 2),
        d = ymd != null ? n(3) : n(order == 'mdy' ? 2 : 1);
    final check = DateTime.utc(y, m, d);
    if (m != check.month || d != check.day || y < 1900 || y > 2200) {
      throw const FormatException('date / 无效日期');
    }
    final time = parts[4]!.trim();
    if (time.isEmpty) return DateTime(y, m, d);
    final match = RegExp(
      r'^T?(\d{1,2}):(\d{2})(?::(\d{2})(\.\d{1,6})?)?(Z|[+-]\d{2}:?\d{2})?$',
    ).firstMatch(time);
    if (match == null ||
        int.parse(match[1]!) > 23 ||
        int.parse(match[2]!) > 59 ||
        int.parse(match[3] ?? '0') > 59) {
      throw const FormatException('time / 时间');
    }
    return DateTime.parse(
      '${check.toIso8601String().split("T").first}T${match[1]!.padLeft(2, "0")}:${match[2]}:${match[3] ?? "00"}${match[4] ?? ""}${match[5] ?? ""}',
    );
  }

  final logs = <String, WorkoutLog>{}, issues = <HistoryIssue>[];
  final originalIds = <String, String>{};
  final unknownNames = <String>{};
  int _expandedSets = 0;
  void parse(
    HistorySheet sheet, {
    String order = 'auto',
    String defaultUnit = '',
    Map<String, int> mapping = const {},
    String? Function(String name, String id)? resolve,
  }) {
    final rows = sheet.rows;
    if (rows.isEmpty) return;
    if (rows.length > 50001) {
      throw const FormatException('Sheet exceeds 50,000 rows');
    }
    final h = rows.first.map(header).toList();
    final cols = {
      for (final e in aliases.entries)
        e.key: mapping[e.key] ?? h.indexWhere(e.value.contains),
    };
    final required = ['date', 'exercise', 'weight', 'reps'];
    for (final field in required) {
      if (!mapping.containsKey(field) &&
          h.where(aliases[field]!.contains).length > 1) {
        issues.add((
          sheet: sheet.name,
          row: 1,
          reason: 'Select one $field column / 请指定一列',
        ));
        return;
      }
    }
    if (required.any((k) => cols[k]! < 0 || cols[k]! >= h.length) ||
        required.map((k) => cols[k]).toSet().length != required.length) {
      issues.add((
        sheet: sheet.name,
        row: 1,
        reason: 'date / exercise / weight / reps',
      ));
      return;
    }
    final groups =
        <
          String,
          ({
            DateTime t,
            String name,
            Map<String, List<({int index, SetLog set})>> exercises,
            Map<String, String> defs,
            Map<String, String> units,
          })
        >{};
    final issueCount = issues.length;
    final names = <(String, String), String>{};
    final variants = <(String, String), (String, String)>{};
    final indexes = <(String, String), Set<int>>{};
    final explicitSetIds = <(String, String, String)>{};
    for (final (i, r) in rows.skip(1).indexed) {
      String cell(String k) {
        final ix = cols[k] ?? h.indexOf(k);
        return ix >= 0 && ix < r.length ? r[ix].trim() : '';
      }

      try {
        final when = date(cell('date'), uses1904: sheet.uses1904, order: order);
        final name = cell('exercise'),
            session = cell('session'),
            id = cell('log_id');
        final identity = hash(
          id.isEmpty ? [when.toIso8601String(), session] : ['id', id],
        );
        if (id.isNotEmpty) originalIds['history:$identity'] = id;
        final group = groups.putIfAbsent(
          identity,
          () => (t: when, name: session, exercises: {}, defs: {}, units: {}),
        );
        if (group.t != when || group.name != session || name.isEmpty) {
          throw const FormatException('session / 场次不一致');
        }
        String unit(String s) => switch (key(s)) {
          'kg' || '千克' || '公斤' || 'actual_kg' => 'kg',
          'lb' || 'lbs' || '磅' => 'lbs',
          _ => '',
        };
        final declared = unit(h[cols['weight']!]), u = cell('unit');
        final source = u.isNotEmpty
            ? unit(u)
            : declared.isNotEmpty
            ? declared
            : unit(defaultUnit);
        if (source.isEmpty || (declared.isNotEmpty && source != declared)) {
          throw const FormatException('unit / 重量单位');
        }
        final display = unit(cell('display_unit'));
        if (cell('display_unit').isNotEmpty && display.isEmpty) {
          throw const FormatException('display unit / 显示单位');
        }
        int integer(String s, int min, int max) {
          final n = int.tryParse(s);
          if (n == null || n < min || n > max) {
            throw const FormatException('integer / 次数或组数');
          }
          return n;
        }

        double number(String s, double min, double max) {
          final n = double.tryParse(s.replaceAll(',', '.'));
          if (n == null || !n.isFinite || n < min || n > max) {
            throw const FormatException('weight or effort / 重量或用力程度');
          }
          return n;
        }

        final reps = integer(cell('reps'), 0, 999),
            kg = convertWeight(number(cell('weight'), 0, 5000), source, 'kg');
        if (kg > 2000) throw const FormatException('weight / 重量');
        final count = cell('sets').isEmpty ? 1 : integer(cell('sets'), 1, 100);
        _expandedSets += count;
        if (_expandedSets > 150000) {
          throw const FormatException('Split file / 超过十五万组，请拆分文件');
        }
        final def = resolve?.call(name, cell('exercise_id')) ?? '';
        if (def.isEmpty) unknownNames.add(name);
        final labelUnit = display.isEmpty ? source : display;
        final variant = (def.isEmpty ? cell('exercise_id') : def, labelUnit);
        final first = variants.putIfAbsent((identity, name), () => variant);
        // Keep older stable slot IDs for the ordinary, single-variant case.
        // Never let the final row silently relabel earlier sets as a different
        // machine or unit merely because their human-readable names match.
        if (name.contains('\u0000')) {
          throw const FormatException('exercise name / 动作名');
        }
        final groupKey = first == variant
            ? name
            : '$name\u0000${jsonEncode([variant.$1, variant.$2])}';
        names[(identity, groupKey)] = name;
        group.defs[groupKey] = def;
        group.units[groupKey] = labelUnit;
        final sets = group.exercises.putIfAbsent(groupKey, () => []);
        final used = indexes.putIfAbsent((identity, groupKey), () => {});
        final start = cell('set').isEmpty
            ? sets.length + 1
            : integer(cell('set'), 1, 10000);
        final status = key(cell('status'));
        if (!{
          '',
          'done',
          'completed',
          '完成',
          'skipped',
          '跳过',
          'pending',
          '待做',
        }.contains(status)) {
          throw const FormatException('status / 状态');
        }
        List<DropSegment> segments(String k) {
          if (cell(k).isEmpty) return [];
          try {
            final raw = jsonDecode(cell(k));
            if (raw is! List) throw const FormatException('segments / 延伸段');
            return decodeDropSegments(raw);
          } on TypeError {
            throw const FormatException('segments / 延伸段');
          }
        }

        final explicit = cell('set_id');
        if (explicit.isNotEmpty &&
            (count != 1 ||
                !explicitSetIds.add((identity, groupKey, explicit)))) {
          throw const FormatException('duplicate set ID / 重复组编号');
        }
        for (var j = 0; j < count; j++) {
          final ix = start + j;
          if (!used.add(ix)) {
            throw const FormatException('duplicate set / 重复组序');
          }
          final rpe = cell('rpe').isEmpty ? null : number(cell('rpe'), 0, 10);
          sets.add((
            index: ix,
            set: SetLog(
              id: explicit.isNotEmpty
                  ? explicit
                  : hash([identity, groupKey, ix]),
              role: cell('role').isEmpty ? SetKinds.working : cell('role'),
              // Unknown historical targets stay absent from the prescription snapshot.
              targetReps: cell('target_reps').isEmpty
                  ? 0
                  : integer(cell('target_reps'), 0, 999),
              completedReps: reps,
              targetWeight: cell('target_kg').isEmpty
                  ? 0
                  : number(cell('target_kg'), 0, 2000),
              weight: kg,
              targetRpe: cell('target_rpe').isEmpty
                  ? null
                  : number(cell('target_rpe'), 0, 10),
              completedRpe: rpe,
              effortSource: cell('effort_source').isEmpty
                  ? null
                  : cell('effort_source'),
              isCompleted: {'', 'done', 'completed', '完成'}.contains(status),
              isSkipped: {'skipped', '跳过'}.contains(status),
              note: cell('note').isEmpty ? null : cell('note'),
              outcome: cell('outcome').isEmpty ? null : cell('outcome'),
              technicalStandard: cell('technical_standard').isEmpty
                  ? null
                  : cell('technical_standard'),
              repsInReserve: cell('rir').isEmpty
                  ? null
                  : integer(cell('rir'), 0, 99),
              equipmentContext: cell('equipment'),
              recordedAt: cell('recorded_at').isEmpty
                  ? null
                  : date(
                      cell('recorded_at'),
                      uses1904: sheet.uses1904,
                      order: order,
                    ),
              dropTargets: segments('drop_targets_json'),
              dropActuals: segments('drop_actuals_json'),
            ),
          ));
        }
      } on FormatException catch (e) {
        issues.add((sheet: sheet.name, row: i + 2, reason: e.message));
      } on TypeError {
        issues.add((
          sheet: sheet.name,
          row: i + 2,
          reason: 'Invalid set data / 无效组数据',
        ));
      }
    }
    if (issues.length != issueCount) {
      return; // Never import half a faulty sheet.
    }
    for (final e in groups.entries) {
      final g = e.value;
      final log = WorkoutLog(
        logId: 'history:${e.key}',
        instanceId: 'history',
        workoutId: 'history',
        workoutName: g.name.isEmpty ? 'Training' : g.name,
        dayLabel: '',
        completedAt: g.t,
        exercises: [
          for (final ex in g.exercises.entries)
            ExerciseLog(
              exerciseId: hash([e.key, ex.key]),
              exerciseDefinitionId: g.defs[ex.key]!,
              exerciseName: names[(e.key, ex.key)]!,
              stageId: 'history',
              displayLoadUnit: g.units[ex.key]!,
              sets: [
                for (final s
                    in ex.value..sort((a, b) => a.index.compareTo(b.index)))
                  s.set,
              ],
            ),
        ],
      );
      if (logs[log.logId] != null && logs[log.logId] != log) {
        issues.add((
          sheet: sheet.name,
          row: 1,
          reason: 'Conflicting session / 同一场次有不同内容',
        ));
      } else {
        logs[log.logId] = log;
      }
    }
  }
}
