/// The app: the design (palette, type, glass) in the app's language, the Material theme
/// made from it, toasts, and the shell of six tabs.
library;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import 'preview.dart';
import 'shell.dart';
import 'state.dart';

class FittinApp extends StatefulWidget {
  const FittinApp({super.key, required this.state, this.preview = Preview.none});

  final AppState state;
  final Preview preview;

  @override
  State<FittinApp> createState() => _FittinAppState();
}

class _FittinAppState extends State<FittinApp> {
  ThemeData? _theme;
  DesignData? _themeOf;
  late final _toastObserver = ToastRouteObserver(widget.state.toasts);

  @override
  void initState() {
    super.initState();
    if (widget.state.phase == Phase.starting) widget.state.start();
  }

  /// Made again only when the palette or the language changes.
  ThemeData _materialTheme(DesignData design) {
    if (_theme == null ||
        !identical(_themeOf!.tokens, design.tokens) ||
        _themeOf!.language != design.language) {
      _theme = buildMaterialTheme(design.tokens, design.type);
      _themeOf = design;
    }
    return _theme!;
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: Builder(
        builder: (context) {
          final app = context.app;
          return DesignHost(
            controller: app.design,
            language: app.language,
            child: Builder(
              builder: (context) => MaterialApp(
                title: 'Fittin',
                debugShowCheckedModeBanner: false,
                theme: _materialTheme(context.design),
                themeAnimationDuration: Duration.zero,
                navigatorKey: app.navigator,
                navigatorObservers: [_toastObserver],
                builder: (context, child) => AppFrame(
                  textScale: widget.preview.textScale,
                  toasts: app.toasts,
                  child: Stack(
                    children: [
                      ?child,
                      if (app.phase == Phase.unavailable) const UnavailableScreen(),
                    ],
                  ),
                ),
                home: Root(initialTab: widget.preview.tab),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// What is around every route: the canvas behind them (seen while routes cross), the
/// language of the text, a preview's text scale, and the toasts.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child, this.textScale, this.toasts});

  final Widget child;
  final double? textScale;
  final ToastController? toasts;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    Widget framed = DefaultTextStyle.merge(
      // Han characters in the shapes of Simplified Chinese.
      style: TextStyle(locale: design.zh ? const Locale('zh', 'CN') : const Locale('en')),
      child: FittinCanvas(child: child),
    );
    if (toasts != null) framed = ToastHost(controller: toasts!, child: framed);
    if (textScale == null) return framed;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale!)),
      child: framed,
    );
  }
}

/// Opening, then the shell.
class Root extends StatelessWidget {
  const Root({super.key, this.initialTab});

  final String? initialTab;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (app.phase == Phase.starting || app.home == null) return const StartingScreen();
    return AppShell(initialTab: initialTab);
  }
}

class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      type: MaterialType.transparency,
      child: FittinCanvas(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
              ),
              const SizedBox(height: Space.x4),
              Text(context.s.t('starting'), style: context.type.label.copyWith(color: t.fgMuted)),
            ],
          ),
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
    final t = context.tokens;
    final type = context.type;
    final web = app.device.isWeb;
    return Material(
      type: MaterialType.transparency,
      child: FittinCanvas(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.column),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(Space.x6),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.surface,
                        border: Border.all(color: t.cardHairline, width: hairline(context)),
                      ),
                      child: Icon(
                        web ? Icons.tab_rounded : Icons.storage_rounded,
                        size: 32,
                        color: t.warning,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.x6),
                  Text(
                    s.t(web ? 'errTabTitle' : 'errOpenTitle'),
                    key: const Key('unavailable'),
                    style: type.title,
                  ),
                  const SizedBox(height: Space.x3),
                  Text(
                    s.t(web ? 'errTabBody' : 'errOpenBody'),
                    style: type.body.copyWith(color: t.fgDim),
                  ),
                  const SizedBox(height: Space.x3),
                  Text(app.unavailableDetail ?? '', style: type.label.copyWith(color: t.fgFaint)),
                  if (web) ...[
                    const SizedBox(height: Space.x6),
                    PrimaryButton(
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
      ),
    );
  }
}
