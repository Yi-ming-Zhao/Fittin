import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/annual_schedule.dart';
import 'package:fittin_v2/src/domain/history_table.dart';
import 'package:fittin_v2/src/domain/personal_training_file.dart';
import 'package:fittin_v2/src/domain/plan_table.dart';
import 'package:fittin_v2/src/domain/program_engine.dart';
import 'package:fittin_v2/src/data/database_repository.dart';

void main() {
  test(
    'invalid segments or ambiguous explicit set identifiers block the whole sheet with the original row number',
    () {
      for (final extra in [
        ('drop_actuals_json', '{}', '1'),
        ('drop_actuals_json', '[null]', '1'),
        ('set_id', 'same', '3'),
      ]) {
        final table = HistoryTable()
          ..parse((
            name: 'log',
            uses1904: false,
            rows: [
              ['date', 'exercise', 'kg', 'reps', extra.$1, 'sets'],
              ['2018-01-03', 'Squat', '80', '5', extra.$2, extra.$3],
            ],
          ));
        expect(table.issues.single.row, 2);
        expect(table.logs, isEmpty);
      }
    },
  );
  test(
    'ten training years reconcile 1560 sessions and 18720 work sets, keeping same-name kg and lb equipment distinct',
    () {
      final book = HistoryTable();
      for (var year = 0; year < 10; year++) {
        final rows = <List<String>>[
          ['date', 'exercise', 'exercise_id', 'weight', 'unit', 'reps', 'sets'],
        ];
        for (var week = 0; week < 52; week++) {
          for (final weekday in [0, 2, 4]) {
            final date = ymd(
              DateTime.utc(
                2014 + year,
                1,
                1,
              ).add(Duration(days: 7 * week + weekday)),
            );
            for (final (id, unit) in [
              ('a', 'kg'),
              ('b', 'lb'),
              ('c', 'kg'),
              ('d', 'kg'),
            ]) {
              rows.add([date, 'Press', id, '80', unit, '8', '3']);
            }
          }
        }
        book.parse((
          name: 'Year $year',
          rows: rows,
          uses1904: false,
        ), resolve: (_, id) => id);
      }
      expect(book.issues, isEmpty);
      expect(book.logs.length, 1560);
      expect(
        book.logs.values.fold<int>(0, (n, w) => n + w.performedSets.length),
        18720,
      );
      final e = book.logs.values.first.exercises;
      expect(e.map((x) => x.exerciseDefinitionId), ['a', 'b', 'c', 'd']);
      expect(e.map((x) => x.displayLoadUnit), ['kg', 'lbs', 'kg', 'kg']);
      expect(e.map((x) => x.exerciseId).toSet().length, 4);
      expect(e.map((x) => x.exerciseName).toSet(), {'Press'});
    },
  );
  test(
    'Chinese and English header units are recognised but target loads are not substituted',
    () {
      for (final v in ['重量kg', '实际重量（公斤）', 'weight [KG]', '千克']) {
        expect(HistoryTable.header(v), 'kg');
      }
      expect(HistoryTable.header('Load (lbs)'), 'lb');
      expect(HistoryTable.header('目标重量 (kg)'), isNot('kg'));
      expect(HistoryTable.header('重量 kg/lb'), isNot('kg'));
    },
  );
  test(
    'inserting recovery into an ongoing phase keeps past sessions and stable identities; a test-day anchor moves remaining work',
    () {
      final a = AnnualSchedule([
        AnnualPhase('p', 'Strength', DateTime(2024, 2, 1), [
          AnnualSlot('done', 's', 'Squat', DateTime(2024, 2, 26)),
          AnnualSlot('next', 'b', 'Bench', DateTime(2024, 2, 29)),
        ]),
        AnnualPhase('q', 'Next', DateTime(2024, 3, 4), []),
      ]);
      final recovery = a.insertRecovery(
        DateTime(2024, 2, 28),
        DateTime(2024, 2, 27),
        id: 'r',
        name: 'Recovery',
      );
      expect(recovery.phases.map((p) => p.id), ['p', 'r', 'r:resume', 'q']);
      expect(ymd(recovery.phases[1].lastDay), '2024-03-05');
      expect(ymd(recovery.phases[2].slots.single.day), '2024-03-07');
      expect(recovery.phases[2].slots.single.id, 'next');
      final moved = a.moveEnd('p', DateTime(2024, 3, 2), DateTime(2024, 2, 27));
      expect(
        moved.phases.first.slots.first.toJson(),
        a.phases.first.slots.first.toJson(),
      );
      expect(ymd(moved.phases.last.start), '2024-03-06');
    },
  );
  test(
    'real XLSX containers with 1904 serial dates and a Chinese export reconcile across a decade',
    () {
      final zip = Archive();
      void put(String path, String xml) {
        final b = utf8.encode(xml);
        zip.addFile(ArchiveFile(path, b.length, b));
      }

      put(
        'xl/workbook.xml',
        '<workbook xmlns:r="r"><workbookPr date1904="1"/><sheets><sheet name="Old" r:id="a"/><sheet name="新表" r:id="b"/></sheets></workbook>',
      );
      put(
        'xl/_rels/workbook.xml.rels',
        '<Relationships><Relationship Id="a" Type="x/worksheet" Target="worksheets/old.xml"/><Relationship Id="b" Type="x/worksheet" Target="worksheets/new.xml"/></Relationships>',
      );
      void tab(String path, List<List<String>> rows) {
        final xml = StringBuffer('<worksheet><sheetData>');
        for (final (i, r) in rows.indexed) {
          xml.write('<row r="${i + 1}">');
          for (final (j, c) in r.indexed) {
            xml.write(
              '<c r="${String.fromCharCode(65 + j)}${i + 1}" t="inlineStr"><is><t>$c</t></is></c>',
            );
          }
          xml.write('</row>');
        }
        xml.write('</sheetData></worksheet>');
        put('xl/worksheets/$path.xml', xml.toString());
      }

      tab('old', [
        ['date', 'exercise', 'lbs', 'reps'],
        [
          '${DateTime.utc(2014, 2, 28).difference(DateTime.utc(1904)).inDays}',
          'Press',
          '110',
          '5',
        ],
      ]);
      tab('new', [
        ['次数', '日期', '公斤', '动作'],
        ['8', '2024年2月29日', '60', '卧推'],
      ]);
      final book = PlanTable.workbook(
            Uint8List.fromList(ZipEncoder().encode(zip)!),
          ),
          result = HistoryTable();
      for (var round = 0; round < 2; round++) {
        for (final (i, name) in book.names.indexed) {
          result.parse((
            name: name,
            rows: book.rows(i),
            uses1904: book.uses1904,
          ));
        }
      }
      expect(result.issues, isEmpty);
      expect(result.logs.values.map((l) => l.completedAt), [
        DateTime(2014, 2, 28),
        DateTime(2024, 2, 29),
      ]);
      expect(
        result.logs.values.first.performedSets.single.weight,
        closeTo(49.895, .01),
      );
    },
  );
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
