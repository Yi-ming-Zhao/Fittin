/// The app: theme, language, and which first screen to show.
library;

import 'package:material_ui/material_ui.dart';

import '../screens/start_screen.dart';
import '../widgets/common.dart';
import '../screens/today_screen.dart';
import 'state.dart';
import 'theme.dart';

class FittinApp extends StatefulWidget {
  const FittinApp({super.key, required this.state});

  final AppState state;

  @override
  State<FittinApp> createState() => _FittinAppState();
}

class _FittinAppState extends State<FittinApp> {
  @override
  void initState() {
    super.initState();
    if (widget.state.phase == Phase.starting) widget.state.start();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: Builder(
        builder: (context) {
          final app = context.app;
          final zh = app.language == 'zh';
          return MaterialApp(
            title: 'Fittin',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(dark: app.dark),
            themeAnimationDuration: Duration.zero,
            scaffoldMessengerKey: app.messenger,
            navigatorKey: app.navigator,
            builder: (context, child) => DefaultTextStyle.merge(
              // Han characters in the shapes of Simplified Chinese.
              style: TextStyle(locale: zh ? const Locale('zh', 'CN') : const Locale('en')),
              child: Stack(
                children: [?child, if (app.phase == Phase.unavailable) const UnavailableScreen()],
              ),
            ),
            home: const Root(),
          );
        },
      ),
    );
  }
}

/// Start when no program is running, Today when one is.
class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (app.phase == Phase.starting || app.home == null) return const StartingScreen();
    return app.home!.run == null ? const StartScreen() : const TodayScreen();
  }
}

class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(height: 16),
            Text(context.s.t('starting'), style: TextStyle(color: p.tx2)),
          ],
        ),
      ),
    );
  }
}

/// Over everything when the core cannot be reached. In a browser that is nearly always
/// a second tab, so it says so.
class UnavailableScreen extends StatelessWidget {
  const UnavailableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final p = context.palette;
    final web = app.device.isWeb;
    return Material(
      color: p.bg,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: columnWidth),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Icon(web ? Icons.tab_rounded : Icons.storage_rounded, size: 40, color: p.ac),
                const SizedBox(height: 16),
                Text(
                  s.t(web ? 'errTabTitle' : 'errOpenTitle'),
                  key: const Key('unavailable'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  s.t(web ? 'errTabBody' : 'errOpenBody'),
                  style: TextStyle(fontSize: 16, height: 1.4, color: p.tx2),
                ),
                const SizedBox(height: 10),
                Text(app.unavailableDetail ?? '', style: TextStyle(fontSize: 12, color: p.tx3)),
                if (web) ...[
                  const SizedBox(height: 16),
                  BigButton(
                    key: const Key('reload'),
                    icon: Icons.refresh_rounded,
                    label: s.t('reload'),
                    onPressed: app.device.reload,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
