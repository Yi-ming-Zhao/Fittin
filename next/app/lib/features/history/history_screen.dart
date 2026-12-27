/// Finished workouts, newest first, under the month they were done in (DESIGN.md §4.5).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../progress/calendar_screen.dart';
import '../summary/summary_screen.dart';
import 'history_strings.dart';
import 'put_away_screen.dart';
import '../../widgets/workout_row.dart';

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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SummaryScreen(workoutId: card.id, mode: SummaryMode.record),
      ),
    );
    if (mounted) await _load(reset: true);
  }

  Future<void> _calendar() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const CalendarScreen()));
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
            key: const Key('history-calendar'),
            icon: Icons.calendar_month_rounded,
            tooltip: w.calendar,
            onPressed: _calendar,
          ),
          GlassIconButton(
            key: const Key('history-menu'),
            icon: Icons.more_horiz_rounded,
            tooltip: w.more,
            onPressed: _menu,
          ),
        ],
      ),
    ];
    final waiting = _more && !_failed;
    final months = <((int, int), List<WorkoutCard>)>[];
    for (final card in _cards) {
      final day = at(card.startedAt);
      final month = (day.year, day.month);
      if (months.lastOrNull?.$1 != month) months.add((month, []));
      months.last.$2.add(card);
    }
    for (final (i, (month, cards)) in months.indexed) {
      final counts = _months[month];
      items.add(
        () => SectionLabel(
          monthText(s, month.$1, month.$2),
          top: i == 0 ? Space.x4 : Space.section,
          trailing: counts == null
              ? null
              : [
                  w.sessions(counts.sessions),
                  if (counts.volume.value > 0) volumeText(counts.volume),
                ].join(' · '),
        ),
      );
      items.add(
        () => WorkoutGroup(
          children: [
            for (final card in cards)
              WorkoutRow(key: Key('workout-${card.id}'), card: card, onTap: () => _open(card)),
            // The next page goes on in this card.
            if (waiting && i == months.length - 1)
              for (var n = 0; n < 2; n++) const WorkoutRowSkeleton(),
          ],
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
    } else if (_cards.isEmpty) {
      items.add(() => const _HistorySkeleton());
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

/// The first page while it is read: a month and its card.
class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(height: Space.x5),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Skeleton(width: 104, height: 10), Skeleton(width: 84, height: 10)],
      ),
      SizedBox(height: Space.x4),
      WorkoutGroup(
        children: [
          WorkoutRowSkeleton(),
          WorkoutRowSkeleton(),
          WorkoutRowSkeleton(),
          WorkoutRowSkeleton(),
          WorkoutRowSkeleton(),
          WorkoutRowSkeleton(),
        ],
      ),
    ],
  );
}
