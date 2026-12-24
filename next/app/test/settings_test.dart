// Settings on the real core: the unit, the language, backups and their restore.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('a backup is made, and restoring it brings the data back', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('me');
    expect(find.byKey(const Key('backups')), findsOneWidget, reason: screenText());
    final daily = (await tester.runAsync(app.core.backups))!;
    expect(daily, hasLength(1), reason: 'opening the app made the daily backup');
    expect(find.textContaining(app.t('bkDaily')), findsOneWidget, reason: screenText());

    // Pounds after the backup; then the backup is restored.
    await app.tap(find.descendant(of: find.byKey(const Key('unit')), matching: find.text('lb')));
    expect(app.state.unit, const WeightUnitLbs());
    await app.tap(find.byKey(const Key('make-backup')));
    expect(find.text(app.t('backupMade')), findsOneWidget);
    expect((await tester.runAsync(app.core.backups))!, hasLength(2));

    await app.tap(
      find.descendant(
        of: find.byKey(Key('backup-${daily.single.name}')),
        matching: find.byType(TextButton),
      ),
    );
    expect(find.text(app.t('restoreQ')), findsOneWidget, reason: 'a restore asks first');
    await app.tapText(app.t('restoreIt'));
    expect(app.state.unit, const WeightUnitKg(), reason: 'the data of the backup is back');
    expect(
      find.byKey(const Key('browse-plans')),
      findsOneWidget,
      reason: 'back on the first screen',
    );
    final after = (await tester.runAsync(app.core.backups))!;
    expect(after.any((backup) => backup.why is BackupWhyBeforeRestore), isTrue);
  });

  testWidgets('on the web there are no backups to show', (tester) async {
    final app = await Harness.start(tester);
    app.device.isWeb = true;
    await app.openTab('me');
    await app.show(find.text(app.t('about')));
    expect(find.text(app.t('about')), findsOneWidget, reason: screenText());
    expect(find.byKey(const Key('backups')), findsNothing);
  });

  testWidgets('the language changes every word, and the choice is kept', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('me');
    await app.tap(
      find.descendant(of: find.byKey(const Key('language')), matching: find.text('中文')),
    );
    expect(app.state.language, 'zh');
    expect(app.device.prefs['language'], 'zh');
    expect(find.text(app.t('settings')), findsWidgets, reason: screenText());
    expect(app.t('settings'), isNot('Settings'));
    final settings = await tester.runAsync(app.core.settings);
    expect(settings!.language, 'zh', reason: 'names come from the core in Chinese');
  });
}
