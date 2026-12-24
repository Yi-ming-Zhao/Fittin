/// The six tabs of the app (1.6): Today, Plans, AI, PR, Body, Me. Each tab keeps its
/// state while another is shown. Tabs that are not built yet say so.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import '../features/session/rest.dart';
import '../screens/settings_screen.dart';
import '../screens/shared.dart' show openSession;
import '../screens/start_screen.dart';
import '../screens/today_screen.dart';
import 'state.dart';

const shellTabs = ['today', 'plans', 'ai', 'pr', 'body', 'me'];

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTab});

  final String? initialTab;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// Tabs are built the first time they are opened, then kept.
  final _opened = <int>{};

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    // The open tab lives in the app state, so a language change or a restore keeps or sets it.
    final index = math.max(0, shellTabs.indexOf(app.tab ?? widget.initialTab ?? 'today'));
    _opened.add(index);
    final media = MediaQuery.of(context);
    final inset = FittinTabBar.height + math.max(media.padding.bottom, FittinTabBar.gap) + Space.x3;
    final items = [
      TabItem(id: 'today', label: s.t('tabToday'), icon: Icons.play_arrow_rounded),
      TabItem(id: 'plans', label: s.t('tabPlans'), icon: Icons.layers_rounded),
      TabItem(id: 'ai', label: s.t('tabAi'), icon: Icons.auto_awesome_rounded),
      TabItem(id: 'pr', label: s.t('tabPr'), icon: Icons.trending_up_rounded),
      TabItem(id: 'body', label: s.t('tabBody'), icon: Icons.accessibility_new_rounded),
      TabItem(id: 'me', label: s.t('tabMe'), icon: Icons.person_outline_rounded),
    ];
    return Stack(
      children: [
        Positioned.fill(
          child: ShellInsets(
            // What a screen pins at its bottom stays clear of the rest.
            bottom: inset + (RestPill.shows(app) ? RestPill.height : 0),
            child: IndexedStack(
              index: index,
              children: [
                for (final (i, tab) in <Widget>[
                  app.home?.run == null ? const StartScreen() : const TodayScreen(),
                  const ComingTab(tab: 'plans', icon: Icons.layers_rounded),
                  const ComingTab(tab: 'ai', icon: Icons.auto_awesome_rounded),
                  const ComingTab(tab: 'pr', icon: Icons.trending_up_rounded),
                  const ComingTab(tab: 'body', icon: Icons.accessibility_new_rounded),
                  const SettingsScreen(),
                ].indexed)
                  _opened.contains(i) ? tab : const SizedBox.shrink(),
              ],
            ),
          ),
        ),
        // A rest that goes on after the session was left.
        Positioned(
          left: 0,
          right: 0,
          bottom: inset,
          child: Center(
            child: RestPill(onOpen: (workout) => openSession(context, id: workout)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: FittinTabBar(
            items: items,
            index: index,
            onChanged: (next) => setState(() => app.tab = shellTabs[next]),
          ),
        ),
      ],
    );
  }
}

/// A tab that is not built yet: its header and a designed empty state.
class ComingTab extends StatelessWidget {
  const ComingTab({super.key, required this.tab, required this.icon});

  final String tab;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final key = '${tab[0].toUpperCase()}${tab.substring(1)}';
    return PageScaffold(
      children: [
        ScreenHeader(eyebrow: s.t('eyebrow$key'), title: s.t('title$key')),
        FittinCard(
          child: EmptyState(
            icon: icon,
            tag: s.t('comingTag'),
            title: s.t('coming${key}Title'),
            body: s.t('coming${key}Body'),
          ),
        ),
      ],
    );
  }
}
