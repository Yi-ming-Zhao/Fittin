/// A program is running: where it is, the days of this week, the chosen day's sets, the
/// open workout, questions about a max, and the maxes.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../app/strings.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import '../widgets/plan_view.dart';
import 'shared.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _starter = WorkoutStarter();
  final _days = <int, PlannedDay>{};
  int _version = -1;
  int? _selected;

  /// The lifter tapped a day; otherwise the next day is shown.
  bool _chosen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    if (app.homeVersion != _version) {
      _version = app.homeVersion;
      _days.clear();
      final run = app.home?.run;
      if (run != null) {
        final days = run.days.map((day) => day.day).toSet();
        if (!_chosen || !days.contains(_selected)) {
          _selected = run.nextDay ?? (run.days.isEmpty ? null : run.days.first.day);
          _chosen = false;
        }
      }
      _loadDay();
    }
  }

  Future<void> _loadDay() async {
    final day = _selected;
    if (day == null || _days.containsKey(day)) return;
    final app = context.appRead;
    final planned = await app.attempt(() => app.core.day(day), retry: again(_loadDay));
    if (planned != null && mounted) setState(() => _days[day] = planned);
  }

  void _select(int day) {
    setState(() {
      _selected = day;
      _chosen = true;
    });
    _loadDay();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final home = app.home!;
    final run = home.run!;
    final selected = run.days.where((day) => day.day == _selected).firstOrNull;
    final Widget? bottom;
    if (home.open.isNotEmpty) {
      bottom = BigButton(
        key: const Key('continue-workout'),
        label: s.t('continueWorkout'),
        icon: Icons.play_arrow_rounded,
        onPressed: () => openSession(context, id: home.open.first.id),
      );
    } else if (selected != null && !selected.done && !run.finished) {
      bottom = BigButton(
        key: const Key('start-day'),
        label: s.t('startDay', {'day': _dayName(s, selected)}),
        icon: Icons.play_arrow_rounded,
        onPressed: () => _starter.start(context, day: selected.day),
      );
    } else {
      bottom = null;
    }
    return Screen(
      eyebrow: dateText(s, DateTime.now().millisecondsSinceEpoch.toDouble()),
      title: s.t('today'),
      subtitle: Text(run.program),
      back: false,
      body: Scroll(
        children: [
          for (final card in home.open) OpenWorkoutBanner(card: card),
          for (final proposal in run.proposals)
            ProposalCard(key: ValueKey(proposal.key), proposal: proposal),
          if (run.finished)
            Panel(
              accent: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Heading(s.t('programDone')), Muted(s.t('programDoneSub'))],
              ),
            ),
          _WeekCard(
            run: run,
            selected: _selected,
            day: _selected == null ? null : _days[_selected],
            onSelect: _select,
            starter: _starter,
          ),
          if (run.maxes.isNotEmpty) _MaxesCard(maxes: run.maxes),
          HomeLinks(starter: _starter),
        ],
      ),
      bottom: bottom,
    );
  }
}

/// "Day 2 · Bench" when the day has a name of its own, else "Day 2".
String _dayName(Strings s, DayCard day) {
  final number = s.t('dayN', {'n': day.day + 1});
  return day.name.isEmpty || day.name == number ? number : day.name;
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({
    required this.run,
    required this.selected,
    required this.day,
    required this.onSelect,
    required this.starter,
  });

  final RunView run;
  final int? selected;
  final PlannedDay? day;
  final ValueChanged<int> onSelect;
  final WorkoutStarter starter;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final kind = switch (run.weekKind) {
      WeekKindDeload() => s.t('kind_deload'),
      WeekKindTaper() => s.t('kind_taper'),
      WeekKindTest() => s.t('kind_test'),
      _ => null,
    };
    final where = run.blocks > 1
        ? s.t('blockWeek', {'b': run.block + 1, 'nb': run.blocks, 'w': run.week + 1})
        : s.t('weekOf', {'n': run.week + 1, 'total': run.weeks});
    // The weeks of the block, not of the program: the program card counts them all.
    final names = [
      if (run.blocks > 1) s.t('blockWeeks', {'n': run.weeks}),
      if (run.blockName.isNotEmpty && run.blocks > 1) run.blockName,
      if (run.weekName.isNotEmpty) run.weekName,
      if (run.round > 0) s.t('round', {'n': run.round + 1}),
    ].join(' · ');
    return Panel(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(where, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                    if (kind != null) Tag(kind, accent: true),
                  ],
                ),
                if (names.isNotEmpty) Muted(names),
                Muted(s.t('anyOrder'), size: 13),
              ],
            ),
          ),
          for (final card in run.days) ...[
            _DayRow(
              card: card,
              next: card.day == run.nextDay,
              on: card.day == selected,
              onTap: () => onSelect(card.day),
            ),
            if (card.day == selected)
              Padding(
                padding: const EdgeInsets.fromLTRB(54, 0, 10, 10),
                child: card.done
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Muted(s.t('dayDone')),
                          const SizedBox(height: 6),
                          OutlinedButton(
                            onPressed: () => starter.start(context, day: card.day),
                            child: Text(s.t('startAgain')),
                          ),
                        ],
                      )
                    : day == null
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 3)),
                      )
                    : PlanView(day: day!),
              ),
          ],
          if (run.days.isEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Muted(s.t('programDoneSub'))),
          SizedBox(height: 0, child: ColoredBox(color: p.borderSubtle)),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.card, required this.next, required this.on, required this.onTap});

  final DayCard card;
  final bool next;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final number = s.t('dayN', {'n': card.day + 1});
    return Material(
      color: on ? p.surfaceHi : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: card.done ? p.accent : p.surfaceSelected,
                  ),
                  child: card.done
                      ? Icon(Icons.check_rounded, size: 20, color: p.accentInk)
                      : Text(
                          '${card.day + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (card.name.isNotEmpty && card.name != number) Muted(number, size: 12.5),
                      Text(
                        card.name.isEmpty ? number : card.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: card.done ? FontWeight.w600 : FontWeight.w700,
                          color: card.done ? p.fgDim : p.fg,
                        ),
                      ),
                      if (!on && card.exercises.isNotEmpty)
                        Muted(card.exercises.join(' · '), size: 12.5, maxLines: 1),
                    ],
                  ),
                ),
                if (card.done)
                  Tag(s.t('doneTag'), icon: Icons.check_rounded, accent: true)
                else if (next)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.accent.withValues(alpha: 0.55), width: 1.5),
                    ),
                    child: Text(
                      s.t('next'),
                      style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MaxesCard extends StatelessWidget {
  const _MaxesCard({required this.maxes});

  final List<MaxView> maxes;

  Future<void> _edit(BuildContext context, MaxView max) async {
    final app = context.appRead;
    final s = app.s;
    final result = await showPad(
      context,
      kind: PadKind.weight,
      title: s.t('setMaxTitle', {'name': liftName(max.name), 'kind': kindText(s, max.kind)}),
      message: kindHelp(s, max.kind),
      value: max.max?.value,
      unit: unitText(max.max?.unit ?? app.unit),
    );
    final value = result?.value;
    if (value == null || value <= 0) return;
    final id = newId();
    final weight = Weight(value: value, unit: max.max?.unit ?? app.unit);
    Future<void> send() async {
      final home = await app.attempt(
        () => app.core.setMax(id: id, lift: max.lift, max: weight),
        retry: send,
      );
      if (home != null) app.showHome(home);
    }

    await send();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Heading(s.t('maxes')),
          for (final max in maxes)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _edit(context, max),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: liftName(max.name),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            TextSpan(
                              text: '  ${kindText(s, max.kind)}',
                              style: TextStyle(color: p.fgDim, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      max.max == null ? s.t('notSet') : weightText(max.max!),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: max.max == null ? p.accent : p.fg,
                        fontFeatures: tabular,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.fgMuted),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
