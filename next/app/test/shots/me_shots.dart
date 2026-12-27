import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/me/me_strings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// Me: the backups of a phone, a file read back in, and the plates of a gym.
void main() => shots('me', (s) async {
  final app = s.app, tester = s.tester;
  Finder key(String name) => find.byKey(Key(name));
  Future<T> ask<T>(Future<T> Function() action) async => (await tester.runAsync(action)) as T;
  Future<void> open(String page) async {
    // From wherever the last picture was.
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle(frames: const Duration(milliseconds: 900));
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

  await open('me-gym');
  await s.picture('gyms', tall: 1900);
  await app.show(key('plate-20-kg'));
  await app.tap(key('plate-20-kg'));
  await s.picture('pairs');
}, looks: const ['en-dark', 'zh-light', 'zh-small']);
