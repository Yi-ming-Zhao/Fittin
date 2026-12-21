/// Unit, language, theme, backups, about, and ending the program.
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import '../design/gallery.dart';
import '../app/preview.dart';

/// The version of the app, from pubspec.yaml.
const appVersion = '2.0.0-alpha';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  About? _about;

  /// Null on the web, where the data lives in the browser and the core keeps no backups.
  List<BackupCard>? _backups;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final about = await app.attempt(app.core.about, retry: again(_load));
    if (about != null && mounted) setState(() => _about = about);
    if (app.device.isWeb) return;
    final backups = await app.attempt(app.core.backups, retry: again(_load));
    if (backups != null && mounted) setState(() => _backups = backups);
  }

  Future<void> _makeBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.appRead;
    final backups = await app.attempt(app.core.makeBackup, retry: again(_makeBackup));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (backups != null) _backups = backups;
    });
    if (backups != null) app.say(app.s.t('backupMade'));
  }

  Future<void> _restore(BackupCard backup) async {
    final app = context.appRead;
    final s = app.s;
    final yes = await confirm(
      context,
      title: s.t('restoreQ'),
      body: s.t('restoreBody', {'when': '${dateText(s, backup.at)} ${timeText(backup.at)}'}),
      yes: s.t('restoreIt'),
      no: s.t('cancel'),
    );
    if (!yes || !mounted) return;
    final home = await app.attempt(
      () => app.core.restoreBackup(backup.name),
      retry: again(() => _restore(backup)),
    );
    if (home == null) return;
    await app.reloadAll(home);
    app.say(app.s.t('backupRestored'));
  }

  Future<void> _endProgram(RunView run) async {
    final app = context.appRead;
    final s = app.s;
    final yes = await confirm(
      context,
      title: s.t('endQ', {'name': run.program}),
      body: s.t('endBody'),
      yes: s.t('endIt'),
      no: s.t('cancel'),
    );
    if (!yes) return;
    final home = await app.attempt(
      () => app.core.endRun(run.id),
      retry: again(() => _endProgram(run)),
    );
    if (home == null) return;
    app.showHome(home);
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final run = app.home?.run;
    final about = _about;
    Widget row(String label, Widget control) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          control,
        ],
      ),
    );
    return Screen(
      title: s.t('settings'),
      eyebrow: Navigator.of(context).canPop() ? null : s.t('eyebrowMe'),
      back: Navigator.of(context).canPop(),
      body: Scroll(
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row(
                  s.t('unit'),
                  Segmented<bool>(
                    key: const Key('unit'),
                    value: app.unit is WeightUnitKg,
                    options: const [(true, 'kg'), (false, 'lb')],
                    onChanged: (kg) =>
                        app.setUnit(kg ? const WeightUnitKg() : const WeightUnitLbs()),
                  ),
                ),
                row(
                  s.t('language'),
                  Segmented<String>(
                    key: const Key('language'),
                    value: app.language,
                    options: const [('en', 'English'), ('zh', '中文')],
                    onChanged: app.setLanguage,
                  ),
                ),
              ],
            ),
          ),
          Panel(
            key: const Key('appearance'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Heading(s.t('appearance')),
                const SizedBox(height: 4),
                const PalettePicker(),
                const SizedBox(height: 16),
                Text(s.t('glassOpacity'), style: const TextStyle(fontWeight: FontWeight.w600)),
                Muted(s.t('glassOpacitySub')),
                Slider(
                  key: const Key('glass-opacity'),
                  value: context.design.glassOpacity,
                  min: Glass.minOpacity,
                  max: Glass.maxOpacity,
                  onChanged: context.design.controller?.setGlassOpacity,
                ),
              ],
            ),
          ),
          if (kDebugMode || showGalleryLink)
            LinkGroup(
              children: [
                LinkRow(
                  icon: Icons.palette_outlined,
                  label: s.t('designGallery'),
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => const GalleryScreen())),
                ),
              ],
            ),
          if (run != null)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Heading(s.t('program')),
                  Text(run.program, style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('end-program'),
                    onPressed: () => _endProgram(run),
                    child: Text(s.t('endProgram')),
                  ),
                ],
              ),
            ),
          if (_backups case final backups?)
            Panel(
              key: const Key('backups'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Heading(s.t('backups')),
                  Muted(s.t('backupsSub')),
                  const SizedBox(height: 6),
                  if (backups.isEmpty) Muted(s.t('noBackups')),
                  for (final backup in backups)
                    _BackupRow(
                      key: Key('backup-${backup.name}'),
                      backup: backup,
                      onRestore: () => _restore(backup),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('make-backup'),
                    onPressed: _busy ? null : _makeBackup,
                    child: Text(s.t('makeBackup')),
                  ),
                ],
              ),
            ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Heading(s.t('about')),
                if (about != null)
                  Muted(
                    s.t('aboutVersion', {
                      'app': appVersion,
                      'core': about.version,
                      'schema': about.schema,
                    }),
                  ),
                const SizedBox(height: 4),
                Muted(s.t('aboutText')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupRow extends StatelessWidget {
  const _BackupRow({super.key, required this.backup, required this.onRestore});

  final BackupCard backup;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final why = s.t(backupWhyKey(backup.why));
    final kb = backup.bytes / 1024;
    final size = kb < 1024
        ? s.t('sizeKb', {'n': kb.ceil()})
        : s.t('sizeMb', {'n': number1(kb / 1024)});
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dateText(s, backup.at)} · ${timeText(backup.at)}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.fg, fontFeatures: tabular),
                ),
                Muted('$why · $size', size: 12.5),
              ],
            ),
          ),
          TextButton(onPressed: onRestore, child: Text(s.t('restore'))),
        ],
      ),
    );
  }
}
