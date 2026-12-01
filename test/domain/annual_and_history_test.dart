import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/annual_schedule.dart';
import 'package:fittin_v2/src/domain/history_table.dart';
import 'package:fittin_v2/src/domain/personal_training_file.dart';
import 'package:fittin_v2/src/domain/plan_table.dart';
import 'package:fittin_v2/src/domain/program_engine.dart';
import 'package:fittin_v2/src/data/database_repository.dart';

void main() {
  test(
    'cross-year phase shift previews exact sessions, protects past, rejects overlaps and keeps session token',
    () {
      final a = AnnualSchedule([
        AnnualPhase('old', 'Old', DateTime(2025, 12, 1), [
          AnnualSlot('old-set', 'D1', 'Squat', DateTime(2025, 12, 30)),
        ]),
        AnnualPhase('strength', 'Strength', DateTime(2025, 12, 31), [
          AnnualSlot('s', 'D2', 'Pull', DateTime(2026, 1, 2)),
        ]),
        AnnualPhase('recover', 'Recovery', DateTime(2026, 2, 1), []),
      ]);
      final next = a.reschedule(
        'strength',
        DateTime(2026, 1, 7),
        DateTime(2025, 12, 30),
      );
      expect(ymd(next.phases[1].slots.single.day), '2026-01-09');
      expect(ymd(next.phases.last.start), '2026-02-08');
      expect(next.phases.first.toJson(), a.phases.first.toJson());
      expect(
        () => a.reschedule(
          'strength',
          DateTime(2025, 12, 30),
          DateTime(2025, 12, 30),
        ),
        throwsFormatException,
      );
      expect(
        () => a.reschedule('old', DateTime(2026, 1, 7), DateTime(2025, 12, 30)),
        throwsFormatException,
      );
      expect(
        AnnualSchedule.read({annualScheduleKey: next.json}).json,
        next.json,
      );
      final instance = StoredTrainingInstance(
        instanceId: 'i',
        templateId: 't',
        currentWorkoutIndex: 1,
        states: [],
      );
      expect(
        buildWorkoutScheduleToken(instance),
        buildWorkoutScheduleToken(
          instance.copyWith(engineState: {annualScheduleKey: next.json}),
        ),
      );
    },
  );
  test(
    'ten years of mixed sheets, multiple sessions, kg/lb, identical sets and repeat imports',
    () {
      final table = HistoryTable();
      HistorySheet sheet(int y) => (
        name: '训练 $y',
        uses1904: false,
        rows: PlanTable.text(
          y.isEven
              ? '日期,场次,动作,公斤,次数,组数\n$y-01-02,AM,深蹲,100,5,3\n$y-01-02,PM,卧推,60,8,2'
              : 'Exercise\tdate\tsets\treps\tlbs\tsession\nSquat\t01/02/$y\t3\t5\t220\tAM',
        ),
      );
      for (var y = 2015; y <= 2024; y++) {
        table.parse(sheet(y), order: 'mdy');
      }
      expect(table.issues, isEmpty);
      expect(table.logs.length, 15);
      expect(table.logs.values.expand((l) => l.performedSets).length, 40);
      final first = table.logs.values.first;
      expect(first.completedAt, DateTime(2015, 1, 2));
      expect(first.performedSets.first.weight, closeTo(99.79, .02));
      expect(first.performedSets.map((s) => s.id).toSet().length, 3);
      final ids = table.logs.keys.toList();
      for (var y = 2024; y >= 2015; y--) {
        table.parse(sheet(y), order: 'mdy');
      }
      expect(table.logs.keys, ids);
      expect(table.issues, isEmpty);
      expect(
        PersonalTrainingFile.detached(first, 'A').logId,
        isNot(PersonalTrainingFile.detached(first, 'B').logId),
      );
      expect(
        table.logs.values.every((l) => l.postConclusionSnapshot == null),
        isTrue,
      );
    },
  );
  test(
    'invalid sheet never partially imports, and ambiguous units/dates require choices',
    () {
      final sheet = (
        name: 'legacy',
        uses1904: false,
        rows: PlanTable.text(
          'when,what,how,load\n03/04/2019,row,8,10\n31/02/2019,press,8,6',
        ),
      );
      final t = HistoryTable()
        ..parse(
          sheet,
          mapping: {'date': 0, 'exercise': 1, 'reps': 2, 'weight': 3},
          order: 'dmy',
          defaultUnit: 'kg',
        );
      expect(t.logs, isEmpty);
      expect(t.issues.single.row, 3);
      expect(
        () => HistoryTable.date('03/04/2019', uses1904: false, order: 'auto'),
        throwsFormatException,
      );
      expect(
        HistoryTable.date('1', uses1904: true, order: 'auto'),
        DateTime(1904, 1, 2),
      );
      expect(
        () => HistoryTable.date('60', uses1904: false, order: 'auto'),
        throwsFormatException,
      );
      final conflict = HistoryTable();
      for (final kg in [100, 105]) {
        conflict.parse((
          name: '$kg',
          uses1904: false,
          rows: PlanTable.text('date,exercise,reps,kg\n2017-01-01,Squat,5,$kg'),
        ));
      }
      expect(conflict.issues, isNotEmpty);
      expect(conflict.logs.values.single.performedSets.first.weight, 100);
    },
  );
}
