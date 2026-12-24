/// Finished workouts, newest first, and one of them opened.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import '../features/summary/summary_screen.dart';
import 'shared.dart';

const pageSize = 30;

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _cards = <WorkoutCard>[];
  bool _loading = true;
  bool _more = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    final app = context.appRead;
    setState(() => _loading = true);
    final before = reset || _cards.isEmpty ? null : _cards.last.startedAt;
    final page = await app.attempt(
      () => app.core.history(before: before, limit: pageSize),
      retry: again(() => _load(reset: reset)),
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = page == null;
      if (page == null) return;
      if (reset) _cards.clear();
      _cards.addAll(page);
      _more = page.length == pageSize;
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

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Screen(
      title: s.t('history'),
      subtitle: Text(s.t('historySub')),
      body: Scroll(
        children: [
          if (!_loading && _failed)
            Center(
              child: TextButton(
                onPressed: () => _load(reset: _cards.isEmpty),
                child: Text(s.t('retry')),
              ),
            )
          else if (!_loading && _cards.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Muted(s.t('noHistory'), size: 15)),
            ),
          for (final card in _cards)
            WorkoutRow(key: Key('workout-${card.id}'), card: card, onTap: () => _open(card)),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_more)
            OutlinedButton(onPressed: _load, child: Text(s.t('loadMore'))),
        ],
      ),
    );
  }
}

/// A workout in a list: date, title, minutes and the best set of each exercise.
class WorkoutRow extends StatelessWidget {
  const WorkoutRow({super.key, required this.card, this.onTap, this.trailing});

  final WorkoutCard card;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final end = card.finishedAt;
    final facts = [
      timeText(card.startedAt),
      if (end != null) s.t('minN', {'n': minutesBetween(card.startedAt, end)}),
    ].join(' · ');
    final lines = card.lines.where((line) => line.setsDone > 0 || line.sets > 0).take(6);
    return Panel(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Muted(dateText(s, card.startedAt), size: 13),
                Text(
                  workoutTitle(context, card.title),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Muted(facts, size: 13),
                const SizedBox(height: 4),
                for (final line in lines)
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: line.name),
                        TextSpan(
                          text:
                              '  ${s.t('setsOf', {'done': line.setsDone, 'all': line.sets})}'
                              '${line.best == null ? '' : ' · ${doneText(s, line.best!)}'}',
                          style: TextStyle(color: p.fgDim),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, fontFeatures: tabular),
                  ),
              ],
            ),
          ),
          ?trailing,
          if (onTap != null && trailing == null)
            Icon(Icons.chevron_right_rounded, color: p.fgMuted),
        ],
      ),
    );
  }
}
