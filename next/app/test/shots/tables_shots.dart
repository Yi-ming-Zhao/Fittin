import 'package:fittin/app/state.dart';
import 'package:fittin/features/me/table_strings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// Nine weeks of an old log: neither the order of its dates nor its unit is clear.
final oldLog = [
  'Date,Workout,Exercise,Weight,Reps,RPE,Notes',
  for (final (i, day) in const [
    '02/01',
    '05/01',
    '09/01',
    '12/01',
    '03/02',
    '06/02',
    '10/02',
    '02/03',
    '06/03',
    '09/03',
  ].indexed) ...[
    for (var set = 0; set < 3; set++)
      '$day/2023,${i.isEven ? 'Squat day' : 'Bench day'},${i.isEven ? 'Squat' : 'Bench Press'},${(i.isEven ? 140 : 95) + i * 2.5},5,${7 + set / 2},',
    '$day/2023,${i.isEven ? 'Squat day' : 'Bench day'},${i.isEven ? 'Zercher Hold' : 'Barbell Row'},80,8,,',
  ],
].join('\n');

/// Old workouts from tables, the hub, and the two screens before the app is there.
void main() => shots('tables', (s) async {
  final app = s.app;
  Finder key(String name) => find.byKey(Key(name));
  await app.openTab('me');
  await s.picture('hub', tall: 1400);
  await app.show(key('me-data'));
  await app.tap(key('me-data'));
  await app.settle(frames: const Duration(milliseconds: 900));
  await app.show(key('import-tables'));
  await app.tap(key('import-tables'));
  await app.settle(frames: const Duration(milliseconds: 900));
  await s.picture('tables');
  app.phone.files.choose('training 2023.csv', oldLog);
  await app.tap(key('table-file'));
  await s.picture('tables-questions');
  await app.tapText(TableWords(app.state.s).dayFirst);
  await app.tapText('kg');
  await s.picture('tables-preview', tall: 1500);
  app.phone.files.choose('spring.csv', 'day,lift,kg,reps\n2023-03-01,Squat,140,five\n');
  await app.show(key('table-file'));
  await app.tap(key('table-file'));
  await s.picture('tables-problems', tall: 1250);

  // Before the app is there.
  app.state.navigator.currentState!.popUntil((route) => route.isFirst);
  await app.settle();
  Future<void> phase(Phase phase, String name) async {
    app.state.phase = phase;
    app.state.openTab('today');
    await s.tester.pump(const Duration(milliseconds: 100));
    await s.tester.pump(const Duration(seconds: 4));
    await s.picture(name);
  }

  await phase(Phase.starting, 'splash');
  app.state.unavailableDetail = 'disk I/O error';
  await phase(Phase.unavailable, 'no-data');
}, looks: const ['en-dark', 'zh-light', 'en-small']);
