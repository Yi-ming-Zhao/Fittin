/// One change of the plan of the year, with what it would do under it while it is chosen.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/month_grid.dart';
import '../../widgets/set_sheets.dart' show showRepsPad;
import 'editor/editor_frame.dart' show RowOf, showRows;
import 'plans_api.dart';
import 'plans_widgets.dart';
import 'year_strings.dart';

enum YearAct { phase, recovery, start, end, rename, remove }

DateTime dayOf(Date date) => DateTime(date.year, date.month, date.day);
Date dateOf(DateTime day) => Date(year: day.year, month: day.month, day: day.day);

/// The plan after the change; null when nothing was changed.
Future<YearPlan?> showYearSheet(
  BuildContext context, {
  required YearAct act,
  required YearPlan plan,
  YearPhase? phase,
  ProgramCard? program,
}) {
  final s = context.appRead.s;
  return showFittinSheet<YearPlan>(
    context,
    title: s.ys(switch (act) {
      YearAct.phase => 'addPhase',
      YearAct.recovery => 'addRecovery',
      YearAct.start => 'moveStart',
      YearAct.end => 'moveEnd',
      YearAct.rename => 'rename',
      YearAct.remove => 'remove',
    }),
    eyebrow: phase?.name ?? s.ys('yearTitle'),
    builder: (_) => _YearForm(act: act, plan: plan, phase: phase, program: program),
  );
}

class _YearForm extends StatefulWidget {
  const _YearForm({required this.act, required this.plan, this.phase, this.program});

  final YearAct act;
  final YearPlan plan;
  final YearPhase? phase;
  final ProgramCard? program;

  @override
  State<_YearForm> createState() => _YearFormState();
}

class _YearFormState extends State<_YearForm> {
  final _id = 'phase:${newId()}';
  late final _name = TextEditingController();
  late ProgramCard? _program = widget.program;

  /// The lifter wrote a name: another plan does not change it any more.
  bool _named = false;
  late DateTime _day;
  late DateTime _month;
  bool _picking = false;
  int _weeks = 4, _every = 2, _days = 7;

  YearPreview? _preview;
  YearProblem? _problem;
  int _asked = 0;
  bool _saving = false;

  bool get _moves => widget.act == YearAct.start || widget.act == YearAct.end;
  bool get _adds => widget.act == YearAct.phase || widget.act == YearAct.recovery;

  @override
  void initState() {
    super.initState();
    final today = dayOf(widget.plan.today);
    final last = widget.plan.phases.lastOrNull;
    final after = last == null ? today : addDays(dayOf(last.last), 1);
    _day = switch (widget.act) {
      YearAct.start => dayOf(widget.phase!.first),
      YearAct.end => dayOf(widget.phase!.last),
      _ => after.isBefore(today) ? today : after,
    };
    _month = monthOf(_day);
    _picking = _moves;
    _use(_program);
    if (widget.act == YearAct.rename) _name.text = widget.phase!.name;
    if (widget.act == YearAct.recovery) {
      _name.text = context.appRead.s.ys('recovery');
    }
    _ask();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _use(ProgramCard? program) {
    _program = program;
    if (program != null) _weeks = program.weeks.clamp(1, 52);
    if (widget.act == YearAct.phase && !_named) _name.text = program?.name ?? '';
  }

  YearChange get _change => switch (widget.act) {
    YearAct.phase => YearChangeAddPhase(
      id: _id,
      name: _name.text.trim(),
      first: dateOf(_day),
      content: _program == null
          ? PhaseContentDays(days: _days)
          : PhaseContentProgram(program: _program!.id, weeks: _weeks, everyDays: _every),
    ),
    YearAct.recovery => YearChangeAddRecovery(
      id: _id,
      name: _name.text.trim(),
      first: dateOf(_day),
      days: _days,
    ),
    YearAct.start => YearChangeMoveStart(phase: widget.phase!.id, to: dateOf(_day)),
    YearAct.end => YearChangeMoveEnd(phase: widget.phase!.id, to: dateOf(_day)),
    YearAct.rename => YearChangeRename(phase: widget.phase!.id, name: _name.text.trim()),
    YearAct.remove => YearChangeRemove(phase: widget.phase!.id),
  };

  /// Asks the core what the change would do. Only the last answer counts.
  Future<void> _ask() async {
    final app = context.appRead;
    final number = ++_asked;
    final got = await app.attempt(() => app.core.previewYear(_change));
    if (!mounted || number != _asked) return;
    setState(() {
      _preview = got?.$1;
      _problem = got?.$2;
    });
  }

  void _set(VoidCallback change) {
    setState(change);
    _ask();
  }

  Future<void> _save() async {
    if (_saving) return;
    final app = context.appRead;
    setState(() => _saving = true);
    final done = await app.attempt(() => app.core.changeYear(_change));
    if (!mounted) return;
    if (done?.$1 case final after?) return Navigator.of(context).pop(after);
    setState(() {
      _saving = false;
      _problem = done?.$2 ?? _problem;
    });
  }

  Future<void> _number(String title, String unit, int value, ValueChanged<int> onValue) async {
    final s = context.appRead.s;
    final typed = await showRepsPad(
      context,
      title: s.ys(title),
      eyebrow: s.ys(_title),
      value: value.toDouble(),
      unit: s.ys(unit),
    );
    if (typed == null || !mounted) return;
    _set(() => onValue(typed.toInt()));
  }

  String get _title => widget.act == YearAct.recovery ? 'addRecovery' : 'addPhase';

  Future<void> _choose() async {
    final app = context.appRead;
    final s = app.s;
    final programs = await app.attempt(app.core.programs);
    if (programs == null || !mounted) return;
    await showRows(
      context,
      title: s.ys('content'),
      rows: [
        for (final program in programs)
          RowOf(
            key: Key('year-program-${program.id}'),
            program.id == _program?.id ? Icons.check_rounded : Icons.view_week_outlined,
            program.name,
            () => _set(() => _use(program)),
          ),
        RowOf(
          key: const Key('year-program-none'),
          _program == null ? Icons.check_rounded : Icons.event_available_rounded,
          s.ys('noSessions'),
          () => _set(() => _use(null)),
          sub: s.ys('noSessionsSub'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final today = widget.plan.today;
    final remove = widget.act == YearAct.remove;
    final ready = _preview != null && !_saving;
    Widget caption(String text) => Padding(
      padding: const EdgeInsets.only(top: Space.x3, bottom: Space.x1),
      child: Text(text, style: type.label.copyWith(color: t.fgMuted)),
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (remove) Text(s.ys('removeBody'), style: type.body.copyWith(color: t.fgDim)),
          if (widget.act == YearAct.phase)
            RowGroup(
              children: [
                SettingsRow(
                  key: const Key('year-content'),
                  label: s.ys('content'),
                  sub: _program?.name ?? s.ys('noSessions'),
                  onTap: _choose,
                ),
              ],
            ),
          if (_adds || widget.act == YearAct.rename) ...[
            if (_adds) caption(s.ys('name')),
            TextField(
              key: const Key('year-name'),
              controller: _name,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              style: type.body,
              decoration: InputDecoration(hintText: s.ys('name')),
              buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
              onChanged: (_) {
                _named = true;
                _ask();
              },
            ),
          ],
          if (_adds) ...[
            const SizedBox(height: Space.x3),
            RowGroup(
              children: [
                SettingsRow(
                  key: const Key('year-first'),
                  label: s.ys('firstDay'),
                  value: s.yearDay(dateOf(_day), today),
                  chevron: false,
                  onTap: () => setState(() => _picking = !_picking),
                ),
              ],
            ),
          ],
          if (_picking) ...[
            const SizedBox(height: Space.x2),
            _DayPicker(
              plan: widget.plan,
              month: _month,
              chosen: _day,
              onMonth: (month) => setState(() => _month = month),
              onDay: (day) => _set(() {
                _day = day;
                if (_adds) _picking = false;
              }),
            ),
          ],
          if (_adds)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_program != null && widget.act == YearAct.phase) ...[
                  Expanded(
                    child: _Numbered(
                      caption: caption(s.ys('weeks')),
                      cell: NumberCell(
                        key: const Key('year-weeks'),
                        value: '$_weeks',
                        unit: s.ys(_weeks == 1 ? 'weekUnit1' : 'weekUnitN'),
                        label: s.ys('weeks'),
                        onTap: () =>
                            _number('weeks', 'weekUnitN', _weeks, (value) => _weeks = value),
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: _Numbered(
                      caption: caption(s.ys('every')),
                      cell: NumberCell(
                        key: const Key('year-every'),
                        value: '$_every',
                        unit: s.ys(_every == 1 ? 'dayUnit1' : 'dayUnitN'),
                        label: s.ys('every'),
                        onTap: () =>
                            _number('every', 'dayUnitN', _every, (value) => _every = value),
                      ),
                    ),
                  ),
                ] else
                  Expanded(
                    child: _Numbered(
                      caption: caption(s.ys('length')),
                      cell: NumberCell(
                        key: const Key('year-days'),
                        value: '$_days',
                        unit: s.ys(_days == 1 ? 'dayUnit1' : 'dayUnitN'),
                        label: s.ys('length'),
                        onTap: () => _number('length', 'dayUnitN', _days, (value) => _days = value),
                      ),
                    ),
                  ),
              ],
            ),
          if (widget.act != YearAct.rename || _problem != null) ...[
            const SizedBox(height: Space.x4),
            _Outcome(
              plan: widget.plan,
              after: _preview?.after,
              own: _adds ? _id : widget.phase!.id,
              problem: _problem,
            ),
          ],
          const SizedBox(height: Space.x4),
          if (remove)
            SecondaryButton(
              key: const Key('year-save'),
              label: s.ys('remove'),
              danger: true,
              onPressed: ready ? _save : null,
            )
          else
            PrimaryButton(
              key: const Key('year-save'),
              label: s.ys(_adds ? 'add' : 'save'),
              loading: _saving,
              onPressed: ready ? _save : null,
            ),
        ],
      ),
    );
  }
}

class _Numbered extends StatelessWidget {
  const _Numbered({required this.caption, required this.cell});

  final Widget caption;
  final Widget cell;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [caption, cell]);
}

/// A month from today on, with the days that phases already have.
class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.plan,
    required this.month,
    required this.chosen,
    required this.onMonth,
    required this.onDay,
  });

  final YearPlan plan;
  final DateTime month;
  final DateTime chosen;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final today = dayOf(plan.today);
    return MonthGrid(
      month: month,
      first: monthOf(today),
      last: DateTime(today.year + 3, today.month),
      onMonth: onMonth,
      cell: (day) {
        final taken = plan.phases
            .where((one) => !day.isBefore(dayOf(one.first)) && !day.isAfter(dayOf(one.last)))
            .firstOrNull;
        return DayCell(
          key: Key('pick-${day.month}-${day.day}'),
          day: day,
          fill: day == chosen
              ? t.accent
              : taken != null
              ? t.fg.withValues(alpha: t.isDark ? 0.07 : 0.06)
              : null,
          ink: day == chosen ? t.accentInk : null,
          today: day == today,
          selected: day == chosen,
          label: [s.yearDay(dateOf(day), plan.today), ?taken?.name].join(', '),
          onTap: day.isBefore(today) ? null : () => onDay(day),
        );
      },
    );
  }
}

/// The days the phase would have, and the other phases that would move; or why it cannot be.
class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.plan,
    required this.after,
    required this.own,
    required this.problem,
  });

  final YearPlan plan;
  final YearPlan? after;
  final String own;
  final YearProblem? problem;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    if (problem case final problem?) {
      return Row(
        key: const Key('year-problem'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: t.warning),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(s.yearProblem(problem), style: type.body.copyWith(color: t.fg)),
          ),
        ],
      );
    }
    final after = this.after;
    if (after == null) return const SizedBox.shrink();
    final before = {for (final phase in plan.phases) phase.id: phase};
    final mine = after.phases.where((phase) => phase.id == own).firstOrNull;
    final others = [
      for (final phase in after.phases)
        if (phase.id != own)
          if (before[phase.id] case final was?
              when was.first != phase.first || was.last != phase.last)
            (phase, was),
    ];
    if (mine == null && others.isEmpty) return const SizedBox.shrink();
    String span(YearPhase phase) => s.yearSpan(phase.first, phase.last, plan.today);
    final quiet = type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400);
    return Column(
      key: const Key('year-outcome'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mine != null) ...[
          Eyebrow(s.ys('becomes')),
          const SizedBox(height: Space.x1),
          Text(span(mine), style: type.heading.copyWith(fontFeatures: tabular)),
          Text(
            [
              s.yn('days', mine.days),
              if (mine.sessions.isNotEmpty) s.yn('sessions', mine.sessions.length),
            ].join(' · '),
            style: quiet,
          ),
        ],
        if (others.isNotEmpty) ...[
          if (mine != null) const SizedBox(height: Space.x3),
          Eyebrow(s.ys('alsoMoves')),
          for (final (phase, was) in others)
            Padding(
              padding: const EdgeInsets.only(top: Space.x1),
              child: Text.rich(
                TextSpan(
                  text: '${phase.name}  ${span(phase)}',
                  style: type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
                  children: [
                    TextSpan(text: '  ${s.ys('was', {'span': span(was)})}', style: quiet),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
