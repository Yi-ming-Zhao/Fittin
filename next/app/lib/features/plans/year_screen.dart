/// The plan of the year (1.7 "Annual plan"): phases of training and days to recover, one after
/// the other on a calendar. Dates only.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/month_grid.dart';
import 'editor/editor_frame.dart' show RowOf, showRows;
import 'plans_api.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';
import 'year_sheet.dart';
import 'year_strings.dart';

/// [program] is the plan it was opened from: a new phase begins with it.
Future<void> openYear(BuildContext context, {ProgramCard? program}) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => YearScreen(program: program)));

class YearScreen extends StatefulWidget {
  const YearScreen({super.key, this.program});

  final ProgramCard? program;

  @override
  State<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends State<YearScreen> {
  YearPlan? _plan;
  bool _failed = false;
  int _version = -1;

  /// The month that is shown; that of today until the lifter goes on.
  DateTime? _month;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.app.homeVersion;
    if (version == _version) return;
    _version = version;
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    if (_failed) setState(() => _failed = false);
    final plan = await app.attempt(app.core.yearPlan);
    if (!mounted) return;
    setState(() {
      _plan = plan ?? _plan;
      _failed = plan == null && _plan == null;
    });
  }

  Future<void> _change(YearAct act, [YearPhase? phase]) async {
    final after = await showYearSheet(
      context,
      act: act,
      plan: _plan!,
      phase: phase,
      program: widget.program,
    );
    if (after == null || !mounted) return;
    setState(() {
      // What is new or moved is shown.
      final known = {for (final one in _plan!.phases) one.id: one};
      final changed = after.phases.where((one) => known[one.id] != one).firstOrNull;
      if (changed != null) _month = monthOf(dayOf(changed.first));
      _plan = after;
    });
  }

  void _options(YearPhase phase) {
    final s = context.appRead.s;
    showRows(
      context,
      title: phase.name,
      eyebrow: s.yearSpan(phase.first, phase.last, _plan!.today),
      rows: [
        if (phase.toCome)
          RowOf(
            key: const Key('year-start'),
            Icons.first_page_rounded,
            s.ys('moveStart'),
            () => _change(YearAct.start, phase),
            sub: s.ys('moveStartSub'),
            more: true,
          ),
        if (!phase.over)
          RowOf(
            key: const Key('year-end'),
            Icons.last_page_rounded,
            s.ys('moveEnd'),
            () => _change(YearAct.end, phase),
            sub: s.ys('moveEndSub'),
            more: true,
          ),
        RowOf(
          key: const Key('year-rename'),
          Icons.edit_note_rounded,
          s.ys('rename'),
          () => _change(YearAct.rename, phase),
          more: true,
        ),
        if (phase.toCome)
          RowOf(
            key: const Key('year-remove'),
            Icons.delete_outline_rounded,
            s.ys('remove'),
            () => _change(YearAct.remove, phase),
            sub: s.ys('removeSub'),
            danger: true,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final plan = _plan;
    return PageScaffold(
      key: const Key('year-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ps('libTitle'),
          title: s.ys('yearTitle'),
          subtitle: plan == null || plan.unreadable ? null : s.ys('yearSays'),
          bottom: Space.x4,
        ),
        if (plan == null && _failed)
          FittinCard(
            child: ErrorState(title: s.ys('errYear'), body: s.ys('errYearBody'), onRetry: _load),
          )
        else if (plan == null) ...const [
          Skeleton(height: 380, radius: Radii.card),
          SizedBox(height: Space.cardGap),
          SkeletonCard(lines: [0.5, 0.8]),
        ] else if (plan.unreadable)
          EmptyState(icon: Icons.event_busy_rounded, title: s.ys('badTitle'), body: s.ys('badBody'))
        else if (plan.phases.isEmpty)
          EmptyState(
            icon: Icons.calendar_month_rounded,
            title: s.ys('emptyTitle'),
            body: s.ys('emptyBody'),
            action: s.ys('addPhase'),
            onAction: () => _change(YearAct.phase),
            primary: true,
          )
        else
          ..._page(plan),
      ],
    );
  }

  List<Widget> _page(YearPlan plan) {
    final s = context.s;
    final today = dayOf(plan.today);
    final month = _month ?? monthOf(today);
    final first = dayOf(plan.phases.first.first);
    final last = dayOf(plan.phases.last.last);
    return [
      FittinCard(
        padding: const EdgeInsets.fromLTRB(Space.x2, Space.x3, Space.x2, Space.x4),
        child: YearMonth(
          plan: plan,
          month: month,
          first: monthOf(first.isBefore(today) ? first : today),
          last: monthOf(last.isAfter(today) ? last : today),
          onMonth: (month) => setState(() => _month = month),
          onPhase: _options,
        ),
      ),
      SectionLabel(s.ys('phases')),
      for (final (i, phase) in plan.phases.indexed) ...[
        if (i > 0) const SizedBox(height: Space.cardGap),
        _PhaseCard(number: i + 1, phase: phase, today: plan.today, onTap: () => _options(phase)),
      ],
      const SizedBox(height: Space.x5),
      PrimaryButton(
        key: const Key('year-add'),
        icon: Icons.add_rounded,
        label: s.ys('addPhase'),
        onPressed: () => _change(YearAct.phase),
      ),
      const SizedBox(height: Space.x1),
      TextAction(
        key: const Key('year-recovery'),
        label: s.ys('addRecovery'),
        onPressed: () => _change(YearAct.recovery),
      ),
    ];
  }
}

/// A month with the days of the phases: those with a session are stronger.
class YearMonth extends StatelessWidget {
  const YearMonth({
    super.key,
    required this.plan,
    required this.month,
    required this.first,
    required this.last,
    required this.onMonth,
    required this.onPhase,
  });

  final YearPlan plan;
  final DateTime month, first, last;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<YearPhase> onPhase;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final today = dayOf(plan.today);
    final sessions = {
      for (final phase in plan.phases)
        for (final session in phase.sessions) dayOf(session.date): session.name,
    };
    final here = [
      for (final phase in plan.phases)
        if (!dayOf(phase.last).isBefore(month) &&
            dayOf(phase.first).isBefore(DateTime(month.year, month.month + 1)))
          phase.name,
    ];
    return MonthGrid(
      month: month,
      first: first,
      last: last,
      onMonth: onMonth,
      sub: here.isEmpty ? null : here.join(' · '),
      cell: (day) {
        final phase = plan.phases
            .where((one) => !day.isBefore(dayOf(one.first)) && !day.isAfter(dayOf(one.last)))
            .firstOrNull;
        final session = sessions[day];
        return DayCell(
          key: Key('year-${day.month}-${day.day}'),
          day: day,
          fill: session != null
              ? t.accentDim
              : phase != null
              ? t.fg.withValues(alpha: t.isDark ? 0.07 : 0.06)
              : null,
          ink: session != null
              ? t.accent
              : phase != null
              ? t.fgDim
              : null,
          today: day == today,
          selected: false,
          label: [
            s.yearDay(dateOf(day), plan.today),
            ?phase?.name,
            if (phase != null) session ?? s.ys('dayPhase'),
          ].join(', '),
          onTap: phase == null ? null : () => onPhase(phase),
        );
      },
    );
  }
}

class _PhaseCard extends StatelessWidget {
  const _PhaseCard({
    required this.number,
    required this.phase,
    required this.today,
    required this.onTap,
  });

  final int number;
  final YearPhase phase;
  final Date today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final now = !phase.toCome && !phase.over;
    final program = phase.program?.name;
    final next = phase.over
        ? null
        : phase.sessions.where((one) => !dayOf(one.date).isBefore(dayOf(today))).firstOrNull;
    final quiet = type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400);
    return FittinCard(
      key: Key('year-phase-$number'),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (now) ...[ActiveMark(s.ys('now')), const SizedBox(height: Space.x1)],
                Text(
                  phase.name,
                  style: type.heading.copyWith(color: phase.over ? t.fgMuted : null),
                ),
                const SizedBox(height: Space.x1),
                Text(
                  [
                    s.yearSpan(phase.first, phase.last, today),
                    s.yn('days', phase.days),
                    if (phase.over) s.ys('over'),
                  ].join(' · '),
                  style: type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
                ),
                if (program != null || phase.sessions.isNotEmpty)
                  Text(
                    [
                      if (program != phase.name) ?program,
                      if (phase.sessions.isNotEmpty) s.yn('sessions', phase.sessions.length),
                    ].join(' · '),
                    style: quiet,
                  ),
                if (next != null)
                  Text(
                    s.ys('nextSession', {'name': next.name, 'date': s.yearDay(next.date, today)}),
                    style: quiet,
                  ),
              ],
            ),
          ),
          Icon(Icons.more_horiz_rounded, color: t.fgMuted, size: 22),
        ],
      ),
    );
  }
}
