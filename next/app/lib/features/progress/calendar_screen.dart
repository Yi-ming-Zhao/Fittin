/// The training days (1.6 "Training consistency"): a month, the last eight weeks, or the
/// weeks since the program began. A day or a week shows its workouts below, and its cardio.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/cardio_rows.dart';
import '../../widgets/month_grid.dart';
import '../../widgets/workout_row.dart';
import 'progress_widgets.dart';
import 'reads.dart';

enum _View { month, weeks, plan }

DateTime _day(Date date) => DateTime(date.year, date.month, date.day);
Date _date(DateTime day) => Date(year: day.year, month: day.month, day: day.day);

/// The newest first, as the core gives them.
typedef _Days = ({TrainingDays trained, Map<DateTime, List<CardioCard>> cardio});

/// A day, or the days of a week, whose workouts stand below the calendar.
typedef _Chosen = (DateTime first, DateTime last);

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.byPlan = false});

  /// Opens on the weeks of the program, when there is one; else on this month.
  final bool byPlan;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with Reads<_Days, CalendarScreen> {
  late _View _view = widget.byPlan ? _View.plan : _View.month;

  /// The first day of the month that is shown; that of today until the lifter goes back.
  DateTime? _month;

  /// What the lifter tapped; the newest day or week with a workout until then.
  _Chosen? _tapped;

  @override
  Future<_Days> ask(Core core) async {
    final trained = await core.trainingDays();
    final cardio = <DateTime, List<CardioCard>>{};
    for (final card in await core.cardioRecords(limit: _all)) {
      final day = at(card.at);
      (cardio[DateTime(day.year, day.month, day.day)] ??= []).add(card);
    }
    return (trained: trained, cardio: cardio);
  }

  static const _all = 1 << 30;

  void _choose(_Chosen days) => setState(() => _tapped = days);

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final page = answer;
    return PageScaffold(
      key: const Key('calendar-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: w.training, title: w.calendar, bottom: Space.x4),
        if (page == null)
          PageState(
            failed: failed,
            onRetry: read,
            skeleton: const [
              Skeleton(height: 40, radius: Radii.pill),
              Skeleton(height: 380, radius: Radii.card),
              SkeletonCard(leading: true, lines: [0.5, 0.8]),
            ],
          )
        else if (page.trained.days.isEmpty && page.cardio.isEmpty)
          EmptyState(
            icon: Icons.calendar_month_rounded,
            title: w.calendarEmptyTitle,
            body: w.calendarEmptyBody,
          )
        else
          ..._page(page),
      ],
    );
  }

  List<Widget> _page(_Days all) {
    final w = context.w;
    final page = all.trained;
    final cardio = all.cardio;
    if (_view == _View.plan && page.planWeeks.isEmpty) _view = _View.month;
    final days = {for (final day in page.days) _day(day.date): day};
    final chosen = _tapped ?? _newest(all);
    return [
      FittinSegmented<_View>(
        value: _view,
        options: [
          (_View.month, w.month),
          (_View.weeks, w.weeks8),
          if (page.planWeeks.isNotEmpty) (_View.plan, w.plan),
        ],
        onChanged: (view) => setState(() {
          _view = view;
          _tapped = null;
        }),
      ),
      const SizedBox(height: Space.x4),
      if (_view == _View.month)
        _MonthCard(
          month: _shownMonth(page),
          today: _day(page.today),
          first: monthOf(
            [
              if (page.days.isNotEmpty) _day(page.days.last.date),
              if (cardio.isNotEmpty) cardio.keys.last,
            ].reduce((a, b) => a.isBefore(b) ? a : b),
          ),
          days: days,
          cardio: cardio,
          months: page.months,
          chosen: chosen?.$1,
          onMonth: (month) => setState(() {
            _month = month;
            _tapped = null;
          }),
          onDay: (day) => _choose((day, day)),
        )
      else
        _WeeksCard(
          weeks: _view == _View.plan ? page.planWeeks : page.weeks,
          plan: _view == _View.plan,
          today: _day(page.today),
          days: days,
          cardio: cardio,
          chosen: chosen?.$1,
          onWeek: (first) => _choose((first, addDays(first, 6))),
        ),
      HelpText([w.shadeHelp, if (cardio.isNotEmpty) w.markHelp].join(context.s.zh ? '' : ' ')),
      if (chosen != null)
        _Workouts(first: chosen.$1, last: chosen.$2, cardio: _between(cardio, chosen)),
    ];
  }

  DateTime _shownMonth(TrainingDays page) => _month ?? monthOf(_day(page.today));

  static List<CardioCard> _between(Map<DateTime, List<CardioCard>> cardio, _Chosen days) => [
    for (final MapEntry(key: day, value: cards) in cardio.entries)
      if (!day.isBefore(days.$1) && !day.isAfter(days.$2)) ...cards,
  ];

  /// The newest day of the month with a workout or with cardio, or the newest such week.
  _Chosen? _newest(_Days all) {
    final page = all.trained;
    if (_view == _View.month) {
      final month = _shownMonth(page);
      final done = [
        for (final day in page.days) _day(day.date),
        ...all.cardio.keys,
      ].where((day) => monthOf(day) == month);
      if (done.isEmpty) return null;
      final newest = done.reduce((a, b) => a.isAfter(b) ? a : b);
      return (newest, newest);
    }
    final weeks = _view == _View.plan ? page.planWeeks : page.weeks;
    for (final week in weeks.reversed) {
      final days = (_day(week.first), addDays(_day(week.first), 6));
      if (week.workouts > 0 || _between(all.cardio, days).isNotEmpty) return days;
    }
    return null;
  }
}

/// The colour of a trained day and the ink that is easiest to read on it.
(Color, Color) _shade(FittinTheme t, double shade) {
  final fill = t.accent.withValues(alpha: 0.14 + 0.76 * shade);
  final under = Color.alphaBlend(fill, t.surfaceSolid).computeLuminance() + 0.05;
  double against(Color ink) {
    final light = ink.computeLuminance() + 0.05;
    return light > under ? light / under : under / light;
  }

  return (fill, against(t.accentInk) > against(t.fg) ? t.accentInk : t.fg);
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.today,
    required this.first,
    required this.days,
    required this.cardio,
    required this.months,
    required this.chosen,
    required this.onMonth,
    required this.onDay,
  });

  final DateTime month, today;

  /// The month of the first workout or cardio: there is nothing before it.
  final DateTime first;
  final Map<DateTime, TrainedDay> days;
  final Map<DateTime, List<CardioCard>> cardio;
  final List<MonthView> months;
  final DateTime? chosen;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = context.w;
    final now = monthOf(today);
    final sum = months.where((one) => one.year == month.year && one.month == month.month);
    return FittinCard(
      padding: const EdgeInsets.fromLTRB(Space.x2, Space.x2, Space.x2, Space.x3),
      child: Column(
        children: [
          MonthGrid(
            month: month,
            first: first,
            last: now,
            onMonth: onMonth,
            sub: sum.isEmpty
                ? w.workouts(0)
                : w.monthSum(sum.first.sessions, volumeText(sum.first.volume)),
            cell: (day) {
              final trained = days[day];
              final runs = cardio[day]?.length ?? 0;
              final (fill, ink) = trained == null
                  ? (null, null)
                  : _shade(context.tokens, trained.shade);
              return DayCell(
                key: Key('day-${day.year}-${day.month}-${day.day}'),
                day: day,
                fill: fill,
                ink: ink,
                mark: runs > 0 ? context.tokens.info : null,
                today: day == today,
                selected: day == chosen,
                label: w.dayLabel(longDateText(s, day), trained?.workouts ?? 0, runs),
                onTap: day.isAfter(today) ? null : () => onDay(day),
              );
            },
          ),
          if (month != now)
            TextAction(key: const Key('to-today'), label: w.today, onPressed: () => onMonth(now)),
        ],
      ),
    );
  }
}

/// Weeks under each other: when each began, its seven days, and how many were trained.
class _WeeksCard extends StatelessWidget {
  const _WeeksCard({
    required this.weeks,
    required this.plan,
    required this.today,
    required this.days,
    required this.cardio,
    required this.chosen,
    required this.onWeek,
  });

  final List<TrainedWeek> weeks;
  final bool plan;
  final DateTime today;
  final Map<DateTime, TrainedDay> days;
  final Map<DateTime, List<CardioCard>> cardio;
  final DateTime? chosen;
  final ValueChanged<DateTime> onWeek;

  /// How often there was cardio in the week from [first].
  int _runs(DateTime first) =>
      _CalendarScreenState._between(cardio, (first, addDays(first, 6))).length;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    Widget line(Widget left, Widget middle, Widget right) => Row(
      children: [
        SizedBox(width: 56 * scale, child: left),
        Expanded(child: middle),
        SizedBox(width: 34 * scale, child: right),
      ],
    );
    return FittinCard(
      padding: const EdgeInsets.fromLTRB(Space.x2, Space.x4, Space.x2, Space.x2),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x2, 0, Space.x2, Space.x1),
            child: line(const SizedBox.shrink(), const WeekdayLetters(), const SizedBox.shrink()),
          ),
          for (final (i, week) in weeks.indexed)
            if (_day(week.first) case final first)
              Pressable(
                key: Key('week-$i'),
                onTap: () => onWeek(first),
                selected: first == chosen,
                pressedScale: 1,
                haptic: Haptic.selection,
                borderRadius: BorderRadius.circular(Radii.inner),
                semanticLabel:
                    '${plan ? '${w.planWeek(i + 1)}, ' : ''}${w.fromDay(w.day(first))}, '
                    '${w.trained(week.trainedDays)}'
                    '${_runs(first) == 0 ? '' : ', ${w.cardioTimes(_runs(first))}'}',
                excludeChildSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: Targets.min),
                  padding: const EdgeInsets.symmetric(horizontal: Space.x2),
                  decoration: BoxDecoration(
                    color: first == chosen ? t.selectedOverlay : null,
                    borderRadius: BorderRadius.circular(Radii.inner),
                  ),
                  child: line(
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        plan ? w.planWeek(i + 1) : shortDateText(context.s, first),
                        maxLines: 1,
                        style: type.label.copyWith(
                          color: first == chosen ? t.fg : t.fgMuted,
                          fontFeatures: tabular,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: _Square(
                                trained: days[addDays(first, i)],
                                cardio: cardio.containsKey(addDays(first, i)),
                                today: addDays(first, i) == today,
                                future: addDays(first, i).isAfter(today),
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '${week.trainedDays}',
                      textAlign: TextAlign.right,
                      style: type.numInline.copyWith(
                        fontSize: 16,
                        color: week.trainedDays == 0 ? t.fgFaint : null,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// A day of a week row: too small to tap on its own, the whole row is the target.
class _Square extends StatelessWidget {
  const _Square({
    required this.trained,
    required this.cardio,
    required this.today,
    required this.future,
  });

  final TrainedDay? trained;
  final bool cardio, today, future;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox.square(
      dimension: 28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: trained != null
                  ? _shade(t, trained!.shade).$1
                  : future
                  ? null
                  : t.surfaceHi,
              borderRadius: BorderRadius.circular(6),
              border: today
                  ? Border.all(color: t.accent, width: 1.5)
                  : future
                  ? Border.all(color: t.borderSubtle)
                  : null,
            ),
          ),
          if (cardio) Positioned(right: 0, top: 0, child: DayMark(t.info, size: 7)),
        ],
      ),
    );
  }
}

/// The workouts of the chosen days, and below them the cardio.
class _Workouts extends StatefulWidget {
  const _Workouts({required this.first, required this.last, required this.cardio});

  final DateTime first, last;
  final List<CardioCard> cardio;

  @override
  State<_Workouts> createState() => _WorkoutsState();
}

class _WorkoutsState extends State<_Workouts> with Reads<List<WorkoutCard>, _Workouts> {
  @override
  Future<List<WorkoutCard>> ask(Core core) =>
      core.workoutsBetween(_date(widget.first), _date(widget.last));

  @override
  void didUpdateWidget(_Workouts old) {
    super.didUpdateWidget(old);
    if (old.first != widget.first || old.last != widget.last) read();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = context.w;
    final cards = answer;
    final day = widget.first == widget.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          day ? longDateText(s, widget.first) : w.span(_date(widget.first), _date(widget.last)),
        ),
        if (cards == null)
          PageState(
            failed: failed,
            onRetry: read,
            skeleton: const [
              WorkoutGroup(children: [WorkoutRowSkeleton()]),
            ],
          )
        else if (cards.isEmpty && widget.cardio.isEmpty)
          Text(
            day ? w.restDay : w.restWeek,
            style: context.type.label.copyWith(color: context.tokens.fgMuted),
          )
        else if (cards.isNotEmpty)
          WorkoutGroup(
            children: [
              for (final card in cards)
                WorkoutRow(
                  key: Key('workout-${card.id}'),
                  card: card,
                  onTap: () => openWorkout(context, card.id),
                ),
            ],
          ),
        if (cards != null && widget.cardio.isNotEmpty) ...[
          if (cards.isNotEmpty) const SizedBox(height: Space.cardGap),
          RowsCard(
            key: const Key('cardio-card'),
            inset: Space.x4 + 22 + Space.x3,
            children: [
              for (final card in widget.cardio)
                CardioLine(
                  key: Key('cardio-${card.id}'),
                  card: card,
                  day: day ? null : weekdayText(s, at(card.at)),
                  onTap: () => openCardio(context, card.id),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
