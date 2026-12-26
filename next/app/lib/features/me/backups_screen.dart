/// The backups on this device: when each was made and why, what is in one before it is put
/// back, and a way back after that. A browser keeps none, and says what to do instead.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'data_screen.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

/// "Today, 06:12" or "Tue, 22 Dec, 06:12".
String recentText(Strings s, double ms) {
  final day = at(ms), now = DateTime.now();
  final today = day.year == now.year && day.month == now.month && day.day == now.day;
  return today
      ? s.ms('todayAt', {'time': timeText(ms)})
      : s.ms('dayAt', {'day': dateText(s, ms), 'time': timeText(ms)});
}

class BackupsScreen extends StatefulWidget {
  const BackupsScreen({super.key});

  @override
  State<BackupsScreen> createState() => _BackupsScreenState();
}

class _BackupsScreenState extends State<BackupsScreen> {
  List<BackupCard>? _backups;
  Failure? _failure;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (!context.appRead.device.isWeb) _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await readFor(app, app.core.backups);
    if (read == null || !mounted) return;
    setState(() {
      _failure = read.$2;
      _backups = read.$1 ?? _backups;
    });
  }

  Future<void> _make() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.appRead;
    final backups = await app.attempt(app.core.makeBackup, retry: again(_make));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _backups = backups ?? _backups;
    });
    if (backups != null) app.say(app.s.t('backupMade'));
  }

  Future<void> _open(BackupCard backup) async {
    final app = context.appRead;
    final contents = await app.attempt(() => app.core.backupContents(backup.name));
    if (contents == null || !mounted) return;
    final yes = await showFittinSheet<bool>(
      context,
      eyebrow: backupReason(app.s, backup.why),
      title: recentText(app.s, backup.at),
      builder: (_) => _RestoreSheet(contents: contents),
    );
    if (yes ?? false) await restoreBackup(app, backup.name);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final backups = _backups;
    final failure = _failure;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ms('yourData'),
          title: s.ms('backups'),
          subtitle: app.device.isWeb ? null : s.ms('backupsSub'),
        ),
        if (app.device.isWeb)
          FittinCard(
            child: EmptyState(
              icon: Icons.history_toggle_off_rounded,
              title: s.ms('webBackupsTitle'),
              body: s.ms('webBackupsBody'),
              action: s.ms('toExport'),
              onAction: () => openPage<void>(context, const DataScreen()),
            ),
          )
        else if (failure != null)
          PageFailure(title: s.ms('errBackups'), failure: failure, onRetry: _load)
        else if (backups == null)
          const SkeletonCard(lines: [0.5, 0.5, 0.5, 0.5], height: 240)
        else ...[
          PrimaryButton(
            key: const Key('make-backup'),
            label: s.ms('backupNow'),
            loading: _busy,
            onPressed: _busy ? null : _make,
          ),
          SectionLabel(s.ms('onThisDevice'), trailing: '${backups.length}'),
          if (backups.isEmpty)
            FittinCard(
              child: EmptyState(
                icon: Icons.history_rounded,
                title: s.t('noBackups'),
                body: s.ms('backupsSub'),
              ),
            )
          else
            RowGroup(
              children: [
                for (final backup in backups)
                  SettingsRow(
                    key: Key('backup-${backup.name}'),
                    icon: switch (backup.why) {
                      BackupWhyDaily() => Icons.today_rounded,
                      BackupWhyAsked() => Icons.back_hand_outlined,
                      BackupWhyBeforeUpdate() => Icons.system_update_rounded,
                      _ => Icons.settings_backup_restore_rounded,
                    },
                    label: recentText(s, backup.at),
                    sub: backupReason(s, backup.why),
                    value: sizeText(s, backup.bytes),
                    onTap: () => _open(backup),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

String backupReason(Strings s, BackupWhy why) => s.t(backupWhyKey(why));

/// "840 KB" or "1.2 MB".
String sizeText(Strings s, double bytes) {
  final kb = bytes / 1024;
  return kb < 1024 ? s.t('sizeKb', {'n': kb.ceil()}) : s.t('sizeMb', {'n': number1(kb / 1024)});
}

/// Puts a backup in the place of today's data, and offers the way back: what was there is
/// a backup itself now.
Future<void> restoreBackup(AppState app, String name, {bool undo = true}) async {
  final home = await app.attempt(
    () => app.core.restoreBackup(name),
    retry: () => restoreBackup(app, name, undo: undo),
  );
  if (home == null) return;
  final before = undo ? await app.attempt(app.core.backups) : null;
  await app.reloadAll(home);
  final back = before?.where((backup) => backup.why is BackupWhyBeforeRestore).firstOrNull;
  app.say(
    app.s.ms(undo ? 'restored' : 'restoredBack'),
    action: app.s.t('undo'),
    onAction: back == null ? null : () => restoreBackup(app, back.name, undo: false),
    seconds: 10,
  );
}

/// What the lifter gets and what goes, before a backup is put back.
class _RestoreSheet extends StatelessWidget {
  const _RestoreSheet({required this.contents});

  final BackupContents contents;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final newest = contents.newestAt;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            newest == null
                ? s.ms('inItNone')
                : s.mn('inIt', contents.workouts, {'day': dateText(s, newest)}),
            style: type.body,
          ),
          if (contents.missing > 0) ...[
            const SizedBox(height: Space.x3),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.inner + 2),
                border: Border.all(color: t.warning.withValues(alpha: 0.6)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 20, color: t.warning),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: Text(
                      s.mn('notInIt', contents.missing),
                      style: type.label.copyWith(color: t.fg, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Space.x3),
          Text(
            s.ms('restoreSafe'),
            style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: Space.x6),
          PrimaryButton(
            key: const Key('restore'),
            label: s.ms('restoreIt'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: Space.x1),
          Center(
            child: TextAction(
              label: s.t('cancel'),
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ),
        ],
      ),
    );
  }
}
