/// Unit, language, theme, about, and ending the program.
library;

import 'package:material_ui/material_ui.dart';

import '../app/state.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';

/// The version of the app, from pubspec.yaml.
const appVersion = '2.0.0-alpha';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  About? _about;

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
    final home = await app.attempt(() => app.core.endRun(run.id));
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
                row(
                  s.t('theme'),
                  Segmented<bool>(
                    key: const Key('theme'),
                    value: app.dark,
                    options: [(true, s.t('dark')), (false, s.t('light'))],
                    onChanged: app.setDark,
                  ),
                ),
              ],
            ),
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
