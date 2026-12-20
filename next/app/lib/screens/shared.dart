/// Pieces that more than one screen shows: the banner of an open workout, a question
/// about a max, the links at the bottom of the first screen, and starting a workout.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../app/theme.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'discarded_screen.dart';
import 'history_screen.dart';
import 'session_screen.dart';
import 'settings_screen.dart';

/// The title of a workout: its day, or "Your own workout".
String workoutTitle(BuildContext context, String title) =>
    title.isEmpty ? context.s.t('ownWorkout') : title;

/// Opens the session screen and reads Home again when the lifter comes back.
Future<void> openSession(BuildContext context, {required String id, WorkoutView? view}) async {
  final app = context.appRead;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SessionScreen(workoutId: id, initial: view),
    ),
  );
  await app.refreshHome();
}

/// Starts a workout of [day], or an empty one, and opens it. Taps while it starts do
/// nothing more.
class WorkoutStarter {
  bool _busy = false;

  /// [id] is given when trying again, so the core starts one workout.
  Future<void> start(BuildContext context, {int? day, String? id}) async {
    if (_busy) return;
    _busy = true;
    try {
      final app = context.appRead;
      final made = id ?? newId();
      final view = await app.attempt(
        () => app.core.startWorkout(id: made, day: day),
        retry: () {
          if (context.mounted) start(context, day: day, id: made);
        },
      );
      if (view != null && context.mounted) await openSession(context, id: made, view: view);
    } finally {
      _busy = false;
    }
  }
}

class OpenWorkoutBanner extends StatelessWidget {
  const OpenWorkoutBanner({super.key, required this.card});

  final WorkoutCard card;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.palette;
    final twelveHours = DateTime.now().millisecondsSinceEpoch - card.startedAt > 12 * 3600e3;
    final when = twelveHours
        ? s.t('startedOn', {'date': dateText(s, card.startedAt)})
        : s.t('startedAt', {'time': timeText(card.startedAt)});
    return Panel(
      accent: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('inProgress'), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '$when · ${workoutTitle(context, card.title)}',
                  style: TextStyle(fontSize: 14, color: p.tx2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => openSession(context, id: card.id),
            child: Text(s.t('continue')),
          ),
        ],
      ),
    );
  }
}

/// "Raise the bench training max by 2.5 kg?" with Accept and Not now.
class ProposalCard extends StatefulWidget {
  const ProposalCard({super.key, required this.proposal, this.label});

  final ProposalView proposal;
  final String? label;

  @override
  State<ProposalCard> createState() => _ProposalCardState();
}

class _ProposalCardState extends State<ProposalCard> {
  /// Made once, so trying again answers once.
  final _id = newId();
  bool? _answer;

  Future<void> _decide(bool accept) async {
    final app = context.appRead;
    final home = await app.attempt(
      () => app.core.decide(id: _id, proposal: widget.proposal.key, accept: accept),
      retry: again(() => _decide(accept)),
    );
    if (home == null) return;
    if (mounted) setState(() => _answer = accept);
    app.showHome(home);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.palette;
    final fromTo = proposalFromTo(s, widget.proposal);
    if (_answer != null) {
      return Panel(
        child: Row(
          children: [
            Icon(Icons.check_rounded, color: p.acTx),
            const SizedBox(width: 10),
            Expanded(child: Text(s.t(_answer! ? 'propYes' : 'propNo'))),
          ],
        ),
      );
    }
    return Panel(
      accent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.label != null) Muted(widget.label!, size: 12.5),
          Text(
            proposalQuestion(s, widget.proposal),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3),
          ),
          if (fromTo != null) Muted(fromTo, size: 14),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(onPressed: () => _decide(true), child: Text(s.t('accept'))),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(onPressed: () => _decide(false), child: Text(s.t('notNow'))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// History, Discarded, Settings and an empty workout.
class HomeLinks extends StatelessWidget {
  const HomeLinks({super.key, required this.starter, this.empty = true});

  final WorkoutStarter starter;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    void go(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen))
            .then((_) => context.mounted ? context.appRead.refreshHome() : null);
    return LinkGroup(
      children: [
        if (empty)
          LinkRow(
            icon: Icons.add_rounded,
            label: s.t('emptyWorkout'),
            onTap: () => starter.start(context),
          ),
        LinkRow(
          icon: Icons.history_rounded,
          label: s.t('history'),
          onTap: () => go(const HistoryScreen()),
        ),
        LinkRow(
          icon: Icons.delete_outline_rounded,
          label: s.t('discarded'),
          onTap: () => go(const DiscardedScreen()),
        ),
        LinkRow(
          icon: Icons.settings_outlined,
          label: s.t('settings'),
          onTap: () => go(const SettingsScreen()),
        ),
      ],
    );
  }
}

/// The settings button of a bar.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.s.t('settings'),
    icon: const Icon(Icons.settings_outlined),
    onPressed: () =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()))
            .then((_) => context.mounted ? context.appRead.refreshHome() : null),
  );
}
