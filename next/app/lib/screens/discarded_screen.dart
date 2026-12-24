/// Workouts the lifter put away: kept 30 days, and each can be restored.
library;

import 'package:material_ui/material_ui.dart';

import '../app/ids.dart';
import '../app/state.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'history_screen.dart';
import '../features/session/session_screen.dart';

const _day = 24 * 3600 * 1000;

class DiscardedScreen extends StatefulWidget {
  const DiscardedScreen({super.key});

  @override
  State<DiscardedScreen> createState() => _DiscardedScreenState();
}

class _DiscardedScreenState extends State<DiscardedScreen> {
  List<WorkoutCard>? _cards;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final cards = await app.attempt(app.core.discarded, retry: again(_load));
    if (cards != null && mounted) setState(() => _cards = cards);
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
    final cards = _cards;
    final now = DateTime.now().millisecondsSinceEpoch;
    return Screen(
      title: s.t('discarded'),
      subtitle: Text(s.t('discardedSub')),
      body: cards == null
          ? const Center(child: CircularProgressIndicator())
          : Scroll(
              children: [
                if (cards.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(child: Muted(s.t('noDiscarded'), size: 15)),
                  ),
                for (final card in cards)
                  WorkoutRow(
                    card: card,
                    trailing: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Muted(
                          s.n(
                            'daysLeft',
                            (((card.discardedAt ?? now) + 30 * _day - now) / _day).ceil().clamp(
                              1,
                              30,
                            ),
                          ),
                          size: 13,
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () => _restore(card),
                          icon: const Icon(Icons.restore_rounded, size: 20),
                          label: Text(s.t('restore')),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
