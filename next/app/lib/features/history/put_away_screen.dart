/// Workouts the lifter discarded: kept 30 days, and each can be restored.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../screens/session_screen.dart';
import 'history_strings.dart';
import 'workout_row.dart';

const _day = 24 * 3600 * 1000;

class PutAwayScreen extends StatefulWidget {
  const PutAwayScreen({super.key});

  @override
  State<PutAwayScreen> createState() => _PutAwayScreenState();
}

class _PutAwayScreenState extends State<PutAwayScreen> {
  List<WorkoutCard>? _cards;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    setState(() => _failed = false);
    final cards = await app.attempt(app.core.discarded, retry: again(_load));
    if (!mounted) return;
    setState(() {
      _failed = cards == null;
      if (cards != null) _cards = cards;
    });
  }

  /// [id] is given when trying again, so the core restores once.
  Future<void> _restore(WorkoutCard card, {String? id}) async {
    final app = context.appRead;
    final command = id ?? newId();
    final back = await app.attempt(
      () => app.core.command(workout: card.id, id: command, changes: const [ChangeRestore()]),
      retry: again(() => _restore(card, id: command)),
    );
    if (back == null || !mounted) return;
    app.say(app.s.t('restored'));
    await app.refreshHome();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(workoutId: back.id, initial: back),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = HistoryStrings(s);
    final type = context.type;
    final t = context.tokens;
    final cards = _cards;
    final now = DateTime.now().millisecondsSinceEpoch;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          eyebrow: w.title,
          title: w.putAway,
          back: true,
          subtitle: cards == null || cards.isEmpty ? null : w.putAwaySub,
        ),
        if (_failed)
          ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load)
        else if (cards == null)
          for (var i = 0; i < 3; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: Space.x2),
              child: SkeletonCard(leading: true, lines: [0.6, 0.9]),
            )
        else if (cards.isEmpty)
          EmptyState(
            icon: Icons.inventory_2_outlined,
            title: w.putAwayEmpty,
            body: w.putAwayEmptyBody,
          )
        else
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x2),
              child: WorkoutRow(
                card: card,
                withMonth: true,
                footer: Row(
                  children: [
                    Expanded(
                      child: Text(
                        w.daysLeft(
                          (((card.discardedAt ?? now) + 30 * _day - now) / _day).ceil().clamp(
                            1,
                            30,
                          ),
                        ),
                        style: type.label.copyWith(color: t.fgMuted),
                      ),
                    ),
                    SecondaryButton(
                      label: s.t('restore'),
                      icon: Icons.restore_rounded,
                      expand: false,
                      height: Targets.min,
                      onPressed: () => _restore(card),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
