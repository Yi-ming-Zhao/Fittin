/// Today, the first tab (DESIGN.md §4.1): what to train now with every weight worked out,
/// where the program and the lifts stand, and the last workouts.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/open_workout.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/question_card.dart';
import '../../widgets/workout_row.dart';
import '../../widgets/workout_strings.dart';
import '../history/history_screen.dart';
import '../history/put_away_screen.dart';
import '../plans/free_training_screen.dart';
import '../plans/plan_share_sheet.dart';
import '../progress/new_milestones_sheet.dart';
import '../summary/summary_screen.dart';
import 'hero_card.dart';
import 'open_workout_banner.dart';
import 'today_sheets.dart';
import 'today_stats.dart';
import 'today_strings.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _starter = WorkoutStarter();
  final _days = <int, PlannedDay>{};
  int _version = -1;

  /// The day whose weights could not be read.
  int? _failedDay;

  /// The open workout with its sets.
  WorkoutView? _open;
  int? _shown;

  /// The lifter chose a day; otherwise the next day is shown.
  bool _chosen = false;

  /// The program's page, for the weeks of its other blocks, and the run it was read for.
  ProgramView? _program;
  String? _programOf;
  bool _programFailed = false;

  /// Nothing is finished, but discarded workouts wait: they must stay within reach.
  bool _onlyPutAway = false;

  /// The milestones, for the trophy that shows only while some are new.
  List<Milestone> _milestones = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    if (app.homeVersion == _version) return;
    _version = app.homeVersion;
    _days.clear();
    final open = app.home?.open.firstOrNull;
    if (open != null) _loadOpen(open.id);
    if (app.home?.recent.isEmpty ?? false) _loadPutAway();
    _loadMilestones();
    final run = app.home?.run;
    if (run != null) {
      final open = run.days.any((day) => day.day == _shown && !day.done);
      if (!_chosen || !open) {
        _shown = run.nextDay ?? run.days.firstOrNull?.day;
        _chosen = false;
      }
      _loadDay();
      if (run.blocks > 1 && _programOf != run.id) _loadProgram(run.id);
    }
  }

  Future<void> _loadDay() async {
    final day = _shown;
    if (day == null || _days.containsKey(day)) return;
    final app = context.appRead;
    final version = _version;
    final planned = await app.attempt(() => app.core.day(day), retry: again(_loadDay));
    if (!mounted || version != _version) return;
    setState(() {
      _failedDay = planned == null ? day : null;
      if (planned != null) _days[day] = planned;
    });
  }

  /// Asked quietly: until it is there, or when it fails, the card shows the best sets.
  Future<void> _loadOpen(String id) async {
    final version = _version;
    try {
      final view = await context.appRead.core.workout(id);
      if (mounted && version == _version) setState(() => _open = view);
    } on Exception {
      // The session itself says what is wrong when it is opened.
    }
  }

  /// Asked quietly: when it fails there is just no link to them.
  Future<void> _loadPutAway() async {
    var any = false;
    try {
      any = (await context.appRead.core.discarded()).isNotEmpty;
    } on Exception {
      any = false;
    }
    if (mounted && any != _onlyPutAway) setState(() => _onlyPutAway = any);
  }

  /// Asked quietly: when it fails there is just no trophy.
  Future<void> _loadMilestones() async {
    final version = _version;
    try {
      final milestones = await context.appRead.core.milestoneFeed();
      if (mounted && version == _version) setState(() => _milestones = milestones);
    } on Exception {
      // The PR tab says it when they cannot be read.
    }
  }

  Future<void> _showMilestones() async {
    await showNewMilestones(context, _milestones);
    if (mounted) await _loadMilestones();
  }

  Future<void> _loadProgram(String run) async {
    _programOf = run;
    final app = context.appRead;
    // Only the cycle card waits for it, so a failure just leaves that card out.
    final program = await app.attempt(() async {
      final active = (await app.core.programs()).where((card) => card.active).firstOrNull;
      return active == null ? null : app.core.program(active.id);
    });
    if (!mounted) return;
    setState(() {
      _program = program;
      _programFailed = program == null;
    });
  }

  Future<void> _choose(RunView run) async {
    final choice = await chooseDay(context, run: run, shown: _shown);
    if (choice == null || !mounted) return;
    switch (choice) {
      case ShowDay(:final day):
        setState(() {
          _shown = day;
          _chosen = true;
        });
        await _loadDay();
      case SkipThisDay(:final day):
        final w = TodayStrings(context.appRead.s);
        final name = day.name.isEmpty ? w.day(day.day + 1) : day.name;
        await _leaveOut(
          title: w.skipTitle(name),
          body: w.skipBody,
          yes: w.skipYes,
          said: w.skipped(name),
          ask: (core, id) => core.skipDay(id: id, day: day.day),
        );
      case ReleasedChoice(:final day, train: true):
        await _starter.start(context, released: day.at);
      case ReleasedChoice(:final day):
        final w = TodayStrings(context.appRead.s);
        await _leaveOut(
          title: w.leaveTitle,
          body: w.leaveBody,
          yes: w.leaveOut,
          said: w.skipped(day.card.name),
          ask: (core, id) => core.skipReleased(id: id, at: day.at),
        );
    }
  }

  /// Asks once, then leaves out a day.
  Future<void> _leaveOut({
    required String title,
    required String body,
    required String yes,
    required String said,
    required Future<Home> Function(Core core, String id) ask,
  }) async {
    final app = context.appRead;
    final sure = await showFittinDialog<bool>(
      context,
      title: title,
      body: body,
      actions: [DialogAction(app.s.t('cancel'), false), DialogAction(yes, true, primary: true)],
    );
    if (sure != true) return;
    // Made once: asked again, it is one skip.
    final id = newId();
    Future<void> send() async {
      final home = await app.attempt(() => ask(app.core, id), retry: again(send));
      if (home == null) return;
      app.showHome(home);
      app.say(said);
    }

    await send();
  }

  Future<void> _go(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await context.appRead.refreshHome();
  }

  void _browse() => context.appRead.openTab('plans');

  /// Cardio has its own page on the Body tab.
  void _cardio() => context.appRead
    ..openBodyPage(BodyTabPage.cardio)
    ..openTab('body');

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final w = TodayStrings(s);
    final home = app.home!;
    final run = home.run;
    final open = home.open;
    final now = DateTime.now();
    final card = run?.days.where((day) => day.day == _shown).firstOrNull;
    final planned = _shown == null ? null : _days[_shown];

    final Widget hero;
    if (open.isNotEmpty) {
      hero = ResumeHero(
        card: open.first,
        sets: _open?.id == open.first.id ? _open : null,
        program: run?.program,
        onResume: () => openSession(context, id: open.first.id),
      );
    } else if (run == null || run.finished || card == null) {
      hero = ChooseHero(
        finished: run?.program,
        onBrowse: _browse,
        onFree: () => openFreeTraining(context),
        onCardio: _cardio,
      );
    } else {
      hero = SessionHero(
        run: run,
        card: card,
        day: planned,
        onStart: () => _starter.start(context, day: card.day),
        onChoose: () => _choose(run),
        onDetail: () {
          if (planned == null) return;
          showDay(
            context,
            title: card.name.isEmpty ? w.day(card.day + 1) : card.name,
            day: planned,
          );
        },
        onMax: () => showMaxes(context),
        onRetry: planned == null && _failedDay == card.day
            ? () {
                setState(() => _failedDay = null);
                _loadDay();
              }
            : null,
      );
    }

    final cycle = run == null ? null : CyclePlace.of(run, _program);
    // The place of a run of several blocks is known once its program is read.
    final placing = run != null && cycle == null && run.blocks > 1 && !_programFailed;
    final hasStats = cycle != null || placing || home.trends.isNotEmpty;
    final missing = run?.maxes.where((max) => max.max == null).length ?? 0;
    // The hero offers these two itself while there is no plan.
    final quick = open.isNotEmpty || hero is SessionHero;
    // On a wide screen the first of them stands at the top of its own column.
    var top = TwoColumns.of(context);
    double above(double space) {
      final first = top;
      top = false;
      return first ? 0 : space;
    }

    return PageScaffold(
      wide: true,
      children: [
        ScreenHeader(
          key: const Key('today'),
          eyebrow: longDateText(s, now),
          title: w.greeting(now, home.settings.displayName),
          trailing: [
            if (_milestones.any((one) => one.unread))
              GlassIconButton(
                key: const Key('new-milestones'),
                icon: Icons.emoji_events_outlined,
                tooltip: w.newMilestones,
                dot: true,
                onPressed: _showMilestones,
              ),
            if (run != null)
              GlassIconButton(
                key: const Key('today-share'),
                icon: Icons.ios_share_rounded,
                tooltip: w.sharePlan,
                onPressed: () => showPlanShare(context, name: run.program, id: run.programId),
              ),
          ],
        ),
        TwoColumns(
          left: [hero],
          right: [
            for (final other in open.skip(1))
              Padding(
                padding: EdgeInsets.only(top: above(Space.cardGap)),
                child: OpenWorkoutBanner(card: other),
              ),
            for (final proposal in run?.proposals ?? const <ProposalView>[])
              Padding(
                key: ValueKey(proposal.key),
                padding: EdgeInsets.only(top: above(Space.cardGap)),
                child: QuestionCard(proposal: proposal),
              ),
            if (hasStats) ...[
              SizedBox(height: above(Space.cardGap)),
              TodayStats(run: run, cycle: cycle, placing: placing, trends: home.trends),
            ],
            if (home.recent.isNotEmpty)
              SectionLabel(
                w.recent,
                top: above(Space.section),
                link: w.history,
                onLink: () => _go(const HistoryScreen()),
              )
            else if (_onlyPutAway)
              SectionLabel(
                w.recent,
                top: above(Space.section),
                link: WorkoutStrings(s).putAway,
                onLink: () => _go(const PutAwayScreen()),
              )
            else
              SectionLabel(w.recent, top: above(Space.section)),
            if (home.recent.isEmpty)
              FittinCard(
                child: Text(
                  w.noRecent,
                  style: context.type.body.copyWith(color: context.tokens.fgMuted),
                ),
              )
            else
              WorkoutGroup(
                children: [
                  for (final card in home.recent)
                    WorkoutRow(
                      key: Key('recent-${card.id}'),
                      card: card,
                      withMonth: true,
                      onTap: () => _go(SummaryScreen(workoutId: card.id, mode: SummaryMode.record)),
                    ),
                ],
              ),
            if (quick) ...[
              const SizedBox(height: Space.section),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _QuickTile(
                        key: const Key('free-training'),
                        icon: Icons.fitness_center_rounded,
                        label: w.freeTraining,
                        onTap: () => openFreeTraining(context),
                      ),
                    ),
                    const SizedBox(width: Space.cardGap),
                    Expanded(
                      child: _QuickTile(
                        key: const Key('record-cardio'),
                        icon: Icons.directions_run_rounded,
                        label: w.cardio,
                        onTap: _cardio,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (run != null && run.maxes.isNotEmpty) ...[
              const SizedBox(height: Space.cardGap),
              RowGroup(
                children: [
                  SettingsRow(
                    key: const Key('maxes'),
                    icon: Icons.straighten_rounded,
                    label: w.maxes,
                    value: missing == 0 ? null : w.maxesMissing(missing),
                    onTap: () => showMaxes(context),
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// A shortcut (1.6's two tiles under the stats).
class _QuickTile extends StatelessWidget {
  const _QuickTile({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      onTap: onTap,
      padding: const EdgeInsets.all(Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: t.accent),
          const SizedBox(height: Space.x3),
          Text(
            label,
            style: type.heading.copyWith(fontSize: 15, height: 20 / 15, color: t.fg),
          ),
        ],
      ),
    );
  }
}
