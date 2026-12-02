import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/domain/plan_table.dart';
import 'package:fittin_v2/src/domain/set_clip_backup.dart';
import 'package:fittin_v2/src/domain/strength_review_period.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/personal_training_file.dart';
import 'package:fittin_v2/src/domain/strength_archive.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/workout_session_editing.dart';
import 'package:fittin_v2/src/domain/plan_grid_range.dart';

void main() {
  test(
    'multi-cell paste and fill stay within the chosen range across grid pages',
    () {
      final values = List.generate(
        12,
        (i) => ['Lift $i', '3', '5', '60', '90', ''],
      );
      final range = PlanGridRange.parse('b10:c12', 12)!;
      final next = range.apply(values, 'paste', [
        ['4', '6'],
        ['5', '7'],
        ['6', '8'],
      ]);
      expect(next[8], values[8]);
      expect(next[10], ['Lift 10', '5', '7', '60', '90', '']);
      expect(values[10][1], '3');
      final fill = range.apply(next, 'fill', []);
      expect(fill[11].sublist(1, 3), ['4', '6']);
      expect(
        () => range.apply(next, 'paste', [
          ['1'],
        ]),
        throwsFormatException,
      );
      expect(PlanGridRange.parse('A13', 12), null);
      expect(PlanGridRange.parse('D4:B1', 12), null);
    },
  );
  test(
    '30 -> 22.5 -> 15: one set, three recorded segments, prescribed drops are not automatically performed',
    () {
      final drops = [
        DropSegment('middle', 22.5, 8),
        DropSegment('end', 15, 12),
      ];
      final set = SetLog(
        id: 'stable',
        role: 'working',
        weight: 30,
        targetWeight: 30,
        completedReps: 6,
        targetReps: 6,
        isCompleted: true,
        dropTargets: drops,
      );
      expect(set.volumeKg, 180);
      final actual = set.copyWith(dropActuals: drops);
      final w = WorkoutLog(
        logId: 'drop',
        instanceId: 'i',
        workoutId: 'd',
        workoutName: 'Day',
        dayLabel: 'D1',
        completedAt: DateTime(2026),
        exercises: [
          ExerciseLog(
            exerciseId: 'p',
            exerciseName: 'Press',
            stageId: 's',
            sets: [actual],
          ),
        ],
      );
      expect(w.performedSets.length, 1);
      expect(w.volumeKg, 540);
      expect(applySessionToHistory(w, sessionForHistory(w)), w);
      expect(
        PersonalTrainingFile.decode(PersonalTrainingFile.encode([w])).single,
        w,
      );
      expect(SessionSetState.fromJson(actual.toJson()).dropActuals, drops);
      final template = SetDefinition(
        targetReps: 6,
        intensity: 1,
        dropTargets: drops,
      );
      expect(SetDefinition.fromJson(template.toJson()), template);
      expect(
        () => decodeDropSegments([drops.first.toJson(), drops.first.toJson()]),
        throwsFormatException,
      );
      expect(set.copyWith(isSkipped: true, dropActuals: drops).volumeKg, 0);
    },
  );
  test(
    'between sets plate cues distinguish swaps and never infer a previous nonloadable weight',
    () {
      PlateBreakdownResult load(double n, {double collar = 0}) =>
          computePlateBreakdown(
            totalWeight: n,
            unit: 'kg',
            barWeight: 20,
            collarEach: collar,
          );
      final delta = perSidePlateChanges(load(110), load(120))!;
      expect(delta.map((p) => (p.weight, p.count)), [(20.0, -1), (25.0, 1)]);
      expect(perSidePlateChanges(load(103), load(120)), isNull);
      expect(perSidePlateChanges(load(110), load(120, collar: 2.5)), isNull);
      expect(perSidePlateChanges(load(110), load(110)), isEmpty);
    },
  );
  test(
    'history file keeps original bytes attached to an owned existing set only',
    () {
      final w = WorkoutLog(
        logId: 'w',
        instanceId: 'i',
        workoutId: 'd',
        workoutName: 'Squat',
        dayLabel: '1',
        completedAt: DateTime.utc(2025),
        exercises: const [
          ExerciseLog(
            exerciseId: 'slot',
            stageId: 'stage',
            exerciseName: 'squat',
            sets: [
              SetLog(
                role: 'working',
                targetReps: 3,
                completedReps: 3,
                weight: 100,
                targetWeight: 100,
              ),
            ],
          ),
        ],
      );
      final history = PersonalTrainingFile.encode([w]),
          slot = recordedClipSlots(w).single;
      final clip = SetClipBackup(Uint8List.fromList([88, 77]), 'video/mp4', [
        '200\ttest',
      ], []).encode();
      expect(slot.set, 'legacy-0');
      final f = StrengthArchive(history, {slot: clip}).encode();
      final restored = StrengthArchive.decode(f);
      expect(PersonalTrainingFile.decode(restored.history).single, w);
      expect(SetClipBackup.decode(restored.media[slot]!).notes, ['200\ttest']);
      expect(
        localSetClipId('A', slot.log, slot.slot, slot.set),
        isNot(localSetClipId('B', slot.log, slot.slot, slot.set)),
      );
      expect(
        () => StrengthArchive.decode(
          StrengthArchive(history, {
            (log: 'x', slot: 'unknown', set: 's'): clip,
          }).encode(),
        ),
        throwsFormatException,
      );
      f[f.length - 1] ^= 1;
      expect(() => StrengthArchive.decode(f), throwsFormatException);
    },
  );
  test(
    'comparison uses complete local dates and only self-reported effort',
    () {
      final period = StrengthReviewPeriod(DateTime(2024, 3, 1), 7);
      expect(period.start, DateTime(2024, 2, 24));
      expect(period.previous.end, DateTime(2024, 2, 23));
      expect(period.contains(DateTime(2024, 3, 1, 23, 59)), true);
      expect(period.contains(DateTime(2024, 3, 2)), false);
      const set = SetLog(
        id: 'x',
        role: 'working',
        targetReps: 5,
        completedReps: 5,
        targetWeight: 60,
        weight: 60,
        targetRpe: 9,
        completedRpe: 9,
        isCompleted: true,
      );
      final workout = WorkoutLog(
        logId: 'x',
        instanceId: 'p',
        workoutId: 'd',
        workoutName: 'Day',
        dayLabel: 'D1',
        completedAt: period.end,
        exercises: [
          ExerciseLog(
            exerciseId: 's',
            exerciseName: 'Pull',
            stageId: 'a',
            sets: [
              set,
              set.copyWith(effortSource: 'self'),
              set.copyWith(completedRpe: null, repsInReserve: 3),
              set.copyWith(isSkipped: true),
            ],
          ),
        ],
      );
      final m = StrengthReviewMeasures([workout]);
      final base = m.sources.first;
      final probe = RelativeIntensityReview(
        [
          base,
          (
            workout: workout,
            exercise: base.exercise,
            set: set.copyWith(weight: 100),
            number: 4,
          ),
          (
            workout: workout,
            exercise: base.exercise,
            set: set.copyWith(equipmentContext: 'other machine'),
            number: 5,
          ),
          (
            workout: workout,
            exercise: base.exercise,
            set: set.copyWith(outcome: 'assisted'),
            number: 6,
          ),
        ],
        conditionOf(base),
        100,
        60,
      );
      expect(probe.inol, closeTo(set.completedReps / 40, .00001));
      expect(probe.above.length, 2);
      expect(probe.highReps, set.completedReps * 2);
      expect(probe.excluded.length, 2);
      expect(probe.included.single.set.id, 'x');
      expect(m.sources.length, 3);
      expect(m.rated.length, 2);
      expect(m.hardSets.single.number, 2);
      expect(m.volume, 900);
    },
  );
  test(
    'workbook picks named visible tabs by relationship, without executing formulas',
    () {
      final zip = Archive();
      void part(String path, String xml) {
        final b = utf8.encode(xml);
        zip.addFile(ArchiveFile(path, b.length, b));
      }

      part(
        'xl/workbook.xml',
        '<workbook xmlns:r="r"><sheets><sheet name="力量" r:id="b"/><sheet name="Secret" state="hidden" r:id="a"/><sheet name="Accessory" r:id="c"/></sheets></workbook>',
      );
      part(
        'xl/_rels/workbook.xml.rels',
        '<Relationships><Relationship Id="a" Type="x/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="b" Type="x/worksheet" Target="worksheets/sheet3.xml"/><Relationship Id="c" Type="x/worksheet" Target="/xl/worksheets/sheet2.xml"/></Relationships>',
      );
      for (final i in [1, 2, 3]) {
        part(
          'xl/worksheets/sheet$i.xml',
          '<worksheet><row><c r="A1"><v>$i</v></c></row></worksheet>',
        );
      }
      final book = PlanTable.workbook(
        Uint8List.fromList(ZipEncoder().encode(zip)!),
      );
      expect(book.names, ['力量', 'Accessory']);
      expect(book.rows(0).single, ['3']);
      expect(book.rows(1).single, ['2']);
    },
  );
  test('mixed units, decimal commas and ambiguous unit columns', () {
    final rows = PlanTable.parse(
      PlanTable.text(
        'exercise\tsets\treps\tweight\tunit\nRow\t2\t8\t100\tlbs\nCurl\t3\t12\t17,5\tkg',
      ),
    );
    expect(rows.first.kg, closeTo(45.359237, 0.000001));
    expect(rows.last.kg, 17.5);
    for (final table in [
      'exercise,sets,reps,kg,unit\nP,2,3,99,lb',
      'exercise,sets,reps,kg,lb\nP,2,3,99,218',
      'exercise,sets,reps,weight,unit\nP,2,3,99,stone',
    ]) {
      expect(
        () => PlanTable.parse(PlanTable.text(table)),
        throwsFormatException,
      );
    }
  });
  test('portable clip round trip, annotations and integrity rejection', () {
    final bytes = Uint8List.fromList([1, 2, 3, 4, 5]),
        marks = [
          jsonEncode({
            'ms': 900,
            'xy': [
              [.1, .2],
              [.5, .4],
              [.9, .2],
            ],
          }),
        ];
    final data = SetClipBackup(bytes, 'video/webm', [
          '400\t注意起杠',
        ], marks).encode(),
        recovered = SetClipBackup.decode(data);
    expect(recovered.video, orderedEquals(bytes));
    expect(recovered.mime, 'video/webm');
    expect(recovered.notes, ['400\t注意起杠']);
    expect(recovered.marks, marks);
    for (final i in [0, 8, 12, 44, data.length - 1]) {
      final corrupted = Uint8List.fromList(data);
      corrupted[i] ^= 1;
      expect(() => SetClipBackup.decode(corrupted), throwsFormatException);
    }
    expect(
      () => SetClipBackup.decode(Uint8List.fromList(data.sublist(0, 42))),
      throwsFormatException,
    );
    expect(
      () => SetClipBackup(bytes, 'video/mp4', [], [
        '{"ms":0,"xy":[[1,2],[0,0]]}',
      ]).encode(),
      throwsFormatException,
    );
  });
}
