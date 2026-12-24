/// Finished workouts, newest first, under the month they were done in (DESIGN.md §4.5).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../summary/summary_screen.dart';
import 'history_strings.dart';
import 'put_away_screen.dart';
import 'workout_row.dart';

const pageSize = 30;

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _cards = <WorkoutCard>[];
  final _scroll = ScrollController();

  /// What the core counts per month: a page may hold only a part of one.
  Map<(int, int), MonthView> _months = const {};
  bool _loading = false;
  bool _more = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_nearEnd);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _nearEnd() {
    if (_more && !_loading && !_failed && _scroll.position.extentAfter < 600) _load();
  }

  /// [reset] reads as much as is shown again, so a correction shows and the place in the
  /// list is kept.
  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    final app = context.appRead;
    setState(() => _loading = true);
    final before = reset || _cards.isEmpty ? null : _cards.last.startedAt;
    final limit = reset && _cards.length > pageSize ? _cards.length : pageSize;
    final read = await app.attempt(() async {
      final page = await app.core.history(before: before, limit: limit);
      return (page, before == null ? await app.core.months() : null);
    }, retry: again(() => _load(reset: reset)));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = read == null;
      if (read == null) return;
      final (page, months) = read;
      if (reset) _cards.clear();
      _cards.addAll(page);
      _more = page.length == limit;
      if (months != null) _months = {for (final m in months) (m.year, m.month): m};
    });
  }

  Future<void> _open(WorkoutCard card) async {
    await Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SummaryScreen(workoutId: card.id, mode: SummaryMode.record),
          ),
        );
    if (mounted) await _load(reset: true);
  }

  Future<void> _menu() async {
    final s = context.appRead.s;
    final w = HistoryStrings(s);
    final go = await showFittinSheet<bool>(
      context,
      title: w.title,
      builder: (sheet) => RowGroup(
        children: [
          SettingsRow(
            key: const Key('put-away'),
            icon: Icons.inventory_2_outlined,
            label: w.putAway,
            sub: w.putAwayMenu,
            onTap: () => Navigator.of(sheet).pop(true),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const PutAwayScreen()));
    if (mounted) await _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = HistoryStrings(s);
    final items = <Widget Function()>[
      () => ScreenHeader(
        eyebrow: w.eyebrow,
        title: w.title,
        back: true,
        bottom: Space.x2,
        trailing: [
          GlassIconButton(
            key: const Key('history-menu'),
            icon: Icons.more_horiz_rounded,
            tooltip: w.more,
            onPressed: _menu,
          ),
        ],
      ),
    ];
    (int, int)? month;
    for (final card in _cards) {
      final day = at(card.startedAt);
      final its = (day.year, day.month);
      if (its != month) {
        final counts = _months[its];
        final top = month == null ? Space.x4 : Space.section;
        items.add(
          () => SectionLabel(
            monthText(s, its.$1, its.$2),
            top: top,
            trailing: counts == null
                ? null
                : [
                    w.sessions(counts.sessions),
                    if (counts.volume.value > 0) volumeText(counts.volume),
                  ].join(' · '),
          ),
        );
        month = its;
      }
      items.add(
        () => Padding(
          padding: const EdgeInsets.only(bottom: Space.x2),
          child: WorkoutRow(key: Key('workout-${card.id}'), card: card, onTap: () => _open(card)),
        ),
      );
    }
    if (_failed) {
      items.add(
        () => ErrorState(
          title: w.errorTitle,
          body: w.errorBody,
          onRetry: () => _load(reset: _cards.isEmpty),
        ),
      );
    } else if (_cards.isEmpty && !_loading) {
      items.add(
        () => EmptyState(icon: Icons.menu_book_rounded, title: w.emptyTitle, body: w.emptyBody),
      );
    } else if (_loading && _cards.isEmpty || _more) {
      items.add(
        () => Column(
          children: [
            if (_cards.isEmpty) const SizedBox(height: Space.x8),
            for (var i = 0; i < (_cards.isEmpty ? 6 : 2); i++)
              const Padding(
                padding: EdgeInsets.only(bottom: Space.x2),
                child: SkeletonCard(leading: true, lines: [0.6, 0.9]),
              ),
          ],
        ),
      );
    }
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: ListView.builder(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x10),
        itemCount: items.length,
        itemBuilder: (context, i) => items[i](),
      ),
    );
  }
}
