import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/me/me_strings.dart';
import 'package:fittin/features/me/table_strings.dart';
import 'package:flutter/foundation.dart';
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

/// Me: the backups of a phone, a file read back in, and the plates of a gym.
void main() => shots('me', (s) async {
  final app = s.app, tester = s.tester;
  Finder key(String name) => find.byKey(Key(name));
  Future<T> ask<T>(Future<T> Function() action) async => (await tester.runAsync(action)) as T;
  Future<void> open(String page) async {
    await app.openTab('me');
    await app.show(key(page));
    await app.tap(key(page));
    await app.settle(frames: const Duration(milliseconds: 900));
  }

  /// Until the message is gone.
  Future<void> quiet() async {
    await tester.pump(const Duration(seconds: 11));
    await app.settle();
  }

  Future<void> close() => app.tap(find.byTooltip(app.t('close')).last);

  final everything = (await ask(() => app.core.export(const ExportFormatJson()))).text;
  final daily = (await ask(app.core.backups)).last;
  await app.finishDay();
  await open('me-backups');
  await app.tap(key('make-backup'));
  await quiet();
  await s.picture('backups');
  await app.tap(key('backup-${daily.name}'));
  await s.picture('restore');
  await app.tap(key('restore'));
  await s.picture('restored');
  await quiet();

  await open('me-data');
  await s.picture('data', tall: 1150);
  await app.finishDay();
  app.device.picked = everything;
  await app.tap(key('import'));
  await s.picture('import-nothing-new');
  await app.tap(key('import-replace'));
  await s.picture('import-replace');
  await close();
  app.device.isWeb = true;
  await app.tap(key('import'));
  await app.tap(key('import-replace'));
  await s.picture('import-replace-web');
  await close();
  app.device.isWeb = false;

  final home = await ask(app.core.deleteEverything);
  await tester.runAsync(() => app.state.reloadAll(home));
  await app.settle();
  await open('me-data');
  await app.tap(key('import'));
  await s.picture('import-new-app');
  await close();
  await app.startProgram();
  await app.finishDay();
  await open('me-data');
  await app.tap(key('import'));
  await s.picture('import');
  await app.tap(key('import-add'));
  await s.picture('imported');
  await quiet();
  await open('me-data');
  app.device.picked = 'date,time';
  await app.tap(key('import'));
  await s.picture('import-refused');
  await app.tapText(app.state.s.ms('fine'));

  await tester.pumpAndSettle(const Duration(milliseconds: 100));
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

  await open('me-gym');
  await s.picture('gyms', tall: 1900);
  await app.show(key('plate-20-kg'));
  await app.tap(key('plate-20-kg'));
  await s.picture('pairs');
}, looks: const ['en-dark', 'zh-light', 'zh-small']);
