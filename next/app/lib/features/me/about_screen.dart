/// About the app (1.6 `about_screen.dart`): what it is, its version, whether there is a
/// newer one, and the licences of what it is made with (new in 2.0).
library;

import 'package:flutter/foundation.dart' show LicenseEntry, LicenseRegistry;
import 'package:material_ui/material_ui.dart';

import '../../app/splash.dart';
import '../../app/state.dart';
import '../../app/version.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'data_screen.dart';
import 'me_strings.dart';
import 'me_widgets.dart';
import 'updates.dart';

enum _Update { unasked, asking, newest, found, failed }

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  About? _about;
  _Update _update = _Update.unasked;
  Release? _release;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final about = await app.attempt(app.core.about);
    if (about != null && mounted) setState(() => _about = about);
  }

  Future<void> _check() async {
    final device = context.appRead.device;
    setState(() => _update = _Update.asking);
    try {
      final release = Release.parse(await device.fetch(newestRelease));
      if (!mounted) return;
      setState(() {
        _release = release;
        _update = isNewer(release.version, than: appVersion) ? _Update.found : _Update.newest;
      });
    } on Object {
      // No connection, a busy server, an answer that is something else: the page still works.
      if (mounted) setState(() => _update = _Update.failed);
    }
  }

  static String _system(String name) => switch (name) {
    'android' => 'Android',
    'ios' => 'iOS',
    'macos' => 'macOS',
    'linux' => 'Linux',
    'windows' => 'Windows',
    _ => 'Web',
  };

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final type = context.type;
    final about = _about;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: s.ms('hubEyebrow'), title: s.ms('about')),
        FittinCard(
          glow: true,
          highlight: true,
          padding: const EdgeInsets.symmetric(vertical: Space.x8, horizontal: Space.card),
          child: Column(
            // As wide as the card, so that everything is in its middle.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: FittinMark(width: 132)),
              const SizedBox(height: Space.x5),
              const Center(child: Wordmark(size: 26)),
              const SizedBox(height: Space.x2),
              Text(
                s.ms('tagline'),
                textAlign: TextAlign.center,
                style: type.body.copyWith(color: t.fgDim),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.cardGap),
        RowGroup(
          children: [
            SettingsRow(label: s.ms('version'), value: appVersion),
            SettingsRow(
              label: s.ms('coreVersion'),
              value: about == null
                  ? '—'
                  : s.ms('coreValue', {'core': about.version, 'schema': about.schema}),
            ),
            SettingsRow(label: s.ms('runsOn'), value: _system(app.device.system)),
          ],
        ),
        SectionLabel(s.ms('updates')),
        FittinCard(child: _updates(s)),
        const SizedBox(height: Space.section),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('about-privacy'),
              icon: Icons.shield_outlined,
              label: s.ms('dataPrivacy'),
              onTap: () => openPage<void>(context, const DataScreen()),
            ),
            SettingsRow(
              key: const Key('about-licences'),
              icon: Icons.description_outlined,
              label: s.ms('licences'),
              onTap: () => openPage<void>(context, const LicencesScreen()),
            ),
          ],
        ),
      ],
    );
  }

  Widget _updates(Strings s) {
    final t = context.tokens;
    final type = context.type;
    final device = context.appRead.device;
    final release = _release;
    Widget text(String title, String body) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: type.heading),
        const SizedBox(height: Space.x1),
        Text(
          body,
          style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        switch (_update) {
          _Update.unasked || _Update.asking => text(s.ms('updateTitle'), s.ms('updateBody')),
          _Update.newest => text(s.ms('updateNewest'), s.ms('updateNewestBody')),
          _Update.failed => text(s.ms('updateFailed'), s.ms('updateFailedBody')),
          _Update.found => text(
            s.ms('updateFound', {'v': release!.version}),
            s.ms(
              device.isWeb
                  ? 'updateFoundWeb'
                  : release.android != null && device.system == 'android'
                  ? 'updateFoundAndroid'
                  : 'updateFoundBody',
            ),
          ),
        },
        const SizedBox(height: Space.x4),
        switch (_update) {
          _Update.unasked || _Update.asking || _Update.newest => SecondaryButton(
            key: const Key('update-check'),
            label: s.ms(_update == _Update.asking ? 'updateAsking' : 'updateCheck'),
            onPressed: _update == _Update.asking ? null : _check,
          ),
          _Update.failed => SecondaryButton(
            key: const Key('update-page'),
            label: s.ms('updatePage'),
            onPressed: () => device.openUrl(Uri.parse(releasesPage)),
          ),
          _Update.found => PrimaryButton(
            key: const Key('update-get'),
            label: s.ms(
              device.isWeb
                  ? 'updateReload'
                  : release!.android != null && device.system == 'android'
                  ? 'updateGet'
                  : 'updateSee',
            ),
            onPressed: () => device.isWeb
                ? device.reload()
                : device.openUrl(
                    device.system == 'android' ? release!.android ?? release.page : release!.page,
                  ),
          ),
        },
        if (_update == _Update.found)
          Center(
            child: TextAction(
              key: const Key('update-notes'),
              label: s.ms('updateNotes'),
              onPressed: () => device.openUrl(release!.page),
            ),
          ),
        if (_update == _Update.failed)
          Center(
            child: TextAction(label: s.t('retry'), onPressed: _check),
          ),
      ],
    );
  }
}

/// The licences of the fonts and libraries, one row each.
class LicencesScreen extends StatefulWidget {
  const LicencesScreen({super.key});

  @override
  State<LicencesScreen> createState() => _LicencesScreenState();
}

class _LicencesScreenState extends State<LicencesScreen> {
  Map<String, List<LicenseEntry>>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final found = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final package in entry.packages) {
        (found[package] ??= []).add(entry);
      }
    }
    final names = found.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (mounted) setState(() => _entries = {for (final name in names) name: found[name]!});
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final entries = _entries;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ms('about'),
          title: s.ms('licences'),
          subtitle: s.ms('licencesSub'),
        ),
        if (entries == null)
          const SkeletonCard(lines: [0.5, 0.6, 0.4, 0.5], height: 240)
        else
          RowGroup(
            children: [
              for (final MapEntry(key: name, value: licences) in entries.entries)
                SettingsRow(
                  key: Key('licence-$name'),
                  label: name,
                  onTap: () => openPage<void>(context, _LicenceScreen(name, licences)),
                ),
            ],
          ),
      ],
    );
  }
}

class _LicenceScreen extends StatelessWidget {
  const _LicenceScreen(this.name, this.licences);

  final String name;
  final List<LicenseEntry> licences;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: context.s.ms('licences'), title: name),
        for (final licence in licences)
          for (final paragraph in licence.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x3),
              child: Text(
                paragraph.text,
                style: context.type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
              ),
            ),
      ],
    );
  }
}
