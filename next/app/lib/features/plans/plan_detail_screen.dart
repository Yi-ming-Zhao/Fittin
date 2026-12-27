/// A plan's own page: what it is, every week and day in plain words, how its weights move
/// and which maxes it needs, with Start at the bottom (1.6 `_PlanDetailScreen`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'editor/editor_frame.dart' show RowOf, showRows;
import 'plan_day_screen.dart';
import 'plan_editor_screen.dart';
import 'plan_share_sheet.dart';
import 'plan_start.dart';
import 'plan_files.dart';
import 'plan_table_strings.dart';
import 'plan_words.dart';
import 'plans_api.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';
import 'year_screen.dart';
import 'year_strings.dart';

class PlanDetailScreen extends StatefulWidget {
  const PlanDetailScreen({super.key, required this.id});

  final String id;

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  ProgramView? _program;
  Failure? _failure;
  int _version = -1;

  /// The week whose days are shown, from 1; null for the run's own week, or the first.
  int? _week;
  bool _stopping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    if (app.homeVersion != _version) {
      _version = app.homeVersion;
      _load();
    }
  }

  Future<void> _load() async {
    final app = context.appRead;
    final version = _version;
    if (_failure != null) setState(() => _failure = null);
    final loaded = await app.attempt(() async {
      try {
        return (await app.core.program(widget.id), null);
      } on CoreFailed catch (error) {
        return (null, error.failure);
      }
    });
    if (loaded == null || !mounted || version != _version) return;
    setState(() {
      _failure = loaded.$2;
      _program = loaded.$1 ?? _program;
    });
  }

  Future<void> _manage(ProgramView program, RunView run) async {
    final app = context.appRead;
    final s = app.s;
    final choice = await showFittinSheet<String>(
      context,
      eyebrow: program.program.name,
      title: s.ps('manage'),
      builder: (context) => SingleChildScrollView(
        child: RowGroup(
          children: [
            SettingsRow(
              key: const Key('plan-to-today'),
              icon: Icons.play_arrow_rounded,
              label: s.ps('toToday'),
              onTap: () => Navigator.of(context).pop('today'),
            ),
            SettingsRow(
              key: const Key('plan-restart'),
              icon: Icons.replay_rounded,
              label: s.ps('restart'),
              sub: s.ps('restartSub'),
              onTap: () => Navigator.of(context).pop('restart'),
            ),
            SettingsRow(
              key: const Key('plan-stop'),
              icon: Icons.stop_circle_outlined,
              label: s.ps('stop'),
              sub: s.ps('stopSub'),
              danger: true,
              chevron: false,
              onTap: () => Navigator.of(context).pop('stop'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'today':
        Navigator.of(context).popUntil((route) => route.isFirst);
        app.openTab('today');
      case 'restart':
        final yes = await showFittinDialog<bool>(
          context,
          title: s.ps('restartTitle'),
          body: s.ps('restartBody'),
          actions: [
            DialogAction(s.t('cancel'), false),
            DialogAction(s.ps('restartYes'), true, primary: true),
          ],
        );
        if (yes == true && mounted) await startPlan(context, program);
      case 'stop':
        final yes = await showFittinDialog<bool>(
          context,
          title: s.ps('stopTitle'),
          body: s.ps('stopBody'),
          actions: [
            DialogAction(s.ps('keep'), false),
            DialogAction(s.ps('stopYes'), true, destructive: true),
          ],
        );
        if (yes == true && mounted) await _stop(program, run);
    }
  }

  Future<void> _stop(ProgramView program, RunView run) async {
    if (_stopping) return;
    final app = context.appRead;
    setState(() => _stopping = true);
    final home = await app.attempt(
      () => app.core.endRun(run.id),
      retry: again(() => _stop(program, run)),
    );
    if (mounted) setState(() => _stopping = false);
    if (home == null) return;
    app.showHome(home);
    app.say(app.s.ps('stopped', {'name': program.program.name}));
  }

  /// What is done with the plan itself, not with its training.
  Future<void> _more(ProgramView program) {
    final s = context.appRead.s;
    final card = program.program;
    return showRows(
      context,
      title: card.name,
      rows: [
        RowOf(
          key: const Key('plan-year-more'),
          Icons.calendar_month_rounded,
          s.ys('planYear'),
          () => openYear(context, program: card),
          more: true,
        ),
        RowOf(
          key: const Key('plan-print'),
          Icons.print_outlined,
          PlanTableWords(s).print,
          () => givePage(context, id: card.id, name: card.name),
          sub: PlanTableWords(s).printSub,
        ),
        RowOf(
          key: const Key('plan-copy'),
          Icons.copy_rounded,
          s.ps('copyPlan'),
          () => _copy(card),
          sub: card.builtin ? s.ps('copyPlanSub') : null,
        ),
        if (!card.builtin) ...[
          RowOf(
            key: const Key('plan-rename'),
            Icons.edit_note_rounded,
            s.ps('rename'),
            () => _rename(card),
            more: true,
          ),
          RowOf(
            key: const Key('plan-delete'),
            Icons.delete_outline_rounded,
            s.ps('deletePlan'),
            card.active ? () => context.appRead.say(s.ps('deleteActive')) : () => _delete(card),
            sub: card.active ? s.ps('deleteActive') : s.ps('deleteSub'),
            danger: true,
          ),
        ],
      ],
    );
  }

  Future<void> _copy(ProgramCard card) async {
    final app = context.appRead;
    final id = 'user-program:${newId()}';
    final saved = await app.attempt(
      () => app.core.copyProgram(card.id, newId: id),
      retry: again(() => _copy(card)),
    );
    if (saved == null) return;
    await app.refreshHome();
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => PlanDetailScreen(id: saved.id)));
    app.say(app.s.ps('copiedPlan', {'name': saved.name}));
  }

  Future<void> _rename(ProgramCard card) async {
    final app = context.appRead;
    final name = await showPlanNameSheet(context, card.name);
    if (name == null || name.isEmpty || name == card.name) return;
    final saved = await app.attempt(() => app.core.renameProgram(card.id, name));
    if (saved != null) await app.refreshHome();
  }

  Future<void> _delete(ProgramCard card) async {
    final app = context.appRead;
    final s = app.s;
    final yes = await showFittinDialog<bool>(
      context,
      title: s.ps('deleteTitle', {'name': card.name}),
      body: s.ps('deleteBody'),
      actions: [
        DialogAction(s.t('cancel'), false),
        DialogAction(s.ps('deletePlan'), true, destructive: true),
      ],
    );
    if (yes != true || !mounted) return;
    final navigator = Navigator.of(context);
    final done = await app.attempt(() async {
      await app.core.deleteProgram(card.id);
      return true;
    });
    if (done != true) return;
    navigator.popUntil((route) => route.isFirst);
    await app.refreshHome();
    app.say(s.ps('deleted', {'name': card.name}));
  }

  /// Goes on with the run that was stopped. A plan that is going on is stopped by it.
  Future<void> _resume(StoppedRun stopped) async {
    final app = context.appRead;
    final s = app.s;
    final running = app.home?.run;
    if (running != null && !running.finished) {
      final yes = await showFittinDialog<bool>(
        context,
        title: s.ps('resumeTitle'),
        body: s.ps('resumeBody', {'name': running.program}),
        actions: [
          DialogAction(s.t('cancel'), false),
          DialogAction(s.ps('resume'), true, primary: true),
        ],
      );
      if (yes != true || !mounted) return;
    }
    if (_stopping) return;
    setState(() => _stopping = true);
    final home = await app.attempt(() => app.core.resumeRun(stopped.run));
    if (!mounted) return;
    setState(() => _stopping = false);
    if (home == null) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.showHome(home);
    app.openTab('today');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final program = _program;
    final failure = _failure;
    if (program == null) {
      return PageScaffold(
        layout: PageLayout.detail,
        children: failure != null
            ? [
                ScreenHeader(back: true, eyebrow: s.ps('libTitle'), title: s.ps('errPlan')),
                FittinCard(
                  child: ErrorState(
                    title: s.ps('errPlan'),
                    body: failureText(s, failure),
                    onRetry: _load,
                  ),
                ),
              ]
            : const [_DetailSkeleton()],
      );
    }
    final home = app.home?.run;
    final run = program.program.active ? home : null;
    final spans = weekSpans(program);
    final now = run == null ? 1 : runWeek(program, run);
    final chosen = _week ?? now;
    final span = spans.where((span) => span.holds(chosen)).firstOrNull ?? spans.firstOrNull;
    final bar = _barHeight(context) + Space.x3 * 2;
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: Stack(
        children: [
          Positioned.fill(
            child: ListView(
              key: const Key('plan-detail'),
              padding: EdgeInsets.fromLTRB(
                Space.side(MediaQuery.sizeOf(context).width),
                Space.x5,
                Space.side(MediaQuery.sizeOf(context).width),
                bar + Space.x3,
              ),
              children: [
                ScreenHeader(
                  back: true,
                  eyebrow: s.ps(program.program.builtin ? 'builtin' : 'custom'),
                  title: program.program.name,
                  bottom: Space.x4,
                  trailing: [
                    GlassIconButton(
                      key: const Key('plan-more'),
                      icon: Icons.more_horiz_rounded,
                      tooltip: s.ps('morePlan'),
                      onPressed: () => _more(program),
                    ),
                  ],
                ),
                if (run != null) ...[
                  ActiveMark(
                    run.finished
                        ? s.ps('activeDone')
                        : s.ps('activeNow', {'i': now, 'n': program.program.weeks}),
                  ),
                  const SizedBox(height: Space.x4),
                ],
                if (program.stopped case final stopped? when run == null) ...[
                  _Stopped(
                    stopped: stopped,
                    week: placeWeek(program, stopped.place),
                    weeks: program.program.weeks,
                    busy: _stopping,
                    onResume: () => _resume(stopped),
                  ),
                  const SizedBox(height: Space.x4),
                ],
                if (program.program.description.isNotEmpty)
                  _Description(program.program.description),
                const SizedBox(height: Space.x5),
                FittinCard(child: PlanStats(program: program.program, large: true)),
                SectionLabel(
                  s.ps('schedule'),
                  trailing: spans.length == 1 && span != null && program.program.weeks > 1
                      ? spanText(s, span)
                      : null,
                ),
                if (spans.length > 1 && span != null) ...[
                  _WeekChips(
                    spans: spans,
                    chosen: span,
                    onChanged: (span) => setState(() => _week = span.first),
                  ),
                  const SizedBox(height: Space.x3),
                ],
                if (span != null)
                  for (final (i, day) in span.week.days.indexed) ...[
                    if (i > 0) const SizedBox(height: Space.cardGap),
                    _DayCard(
                      number: i + 1,
                      day: day,
                      program: program,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlanDayScreen(program: program, span: span, day: i),
                        ),
                      ),
                    ),
                  ],
                if (run != null) ...[
                  const SizedBox(height: Space.cardGap),
                  RowGroup(
                    children: [
                      SettingsRow(
                        key: const Key('plan-year'),
                        icon: Icons.calendar_month_rounded,
                        label: s.ys('planYear'),
                        sub: s.ys('planYearSub'),
                        onTap: () => openYear(context, program: program.program),
                      ),
                    ],
                  ),
                ],
                SectionLabel(s.ps('progression')),
                _Progression(program: program),
                SectionLabel(s.ps('maxes')),
                _Maxes(program: program, active: run != null),
              ],
            ),
          ),
          Positioned(
            left: Space.x3,
            right: Space.x3,
            bottom: Space.x3,
            child: _BottomBar(
              active: run != null,
              busy: _stopping,
              onEdit: () => openPlanEditor(context, program: program.program),
              onShare: () =>
                  showPlanShare(context, name: program.program.name, id: program.program.id),
              onStart: () => startPlan(context, program),
              onManage: run == null ? null : () => _manage(program, run),
            ),
          ),
        ],
      ),
    );
  }

  static double _barHeight(BuildContext context) => Targets.gym + Space.x2 * 2;
}

/// A run that was stopped before its end: where it was, and the way back.
class _Stopped extends StatelessWidget {
  const _Stopped({
    required this.stopped,
    required this.week,
    required this.weeks,
    required this.busy,
    required this.onResume,
  });

  final StoppedRun stopped;
  final int week;
  final int weeks;
  final bool busy;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = context.type;
    final t = context.tokens;
    return FittinCard(
      key: const Key('plan-stopped'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.ps('stoppedIn', {'i': week, 'n': weeks}), style: type.heading),
          const SizedBox(height: Space.x1),
          Text(
            [s.pn('stoppedAfter', stopped.workouts), dateText(s, stopped.endedAt)].join(' · '),
            style: type.label.copyWith(color: t.fgMuted),
          ),
          const SizedBox(height: Space.x4),
          SecondaryButton(
            key: const Key('plan-resume'),
            label: s.ps('resumeAt', {'i': week}),
            icon: Icons.play_arrow_rounded,
            onPressed: busy ? null : onResume,
          ),
        ],
      ),
    );
  }
}

class _Description extends StatefulWidget {
  const _Description(this.text);

  final String text;

  @override
  State<_Description> createState() => _DescriptionState();
}

/// Four lines, and the rest on a tap (1.6 kept it all behind "Training instructions").
class _DescriptionState extends State<_Description> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final style = context.type.body.copyWith(color: t.fgDim);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: 4,
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: Motion.of(context, Motion.card),
              curve: Motion.enter,
              alignment: Alignment.topCenter,
              child: Text(
                widget.text,
                style: style,
                maxLines: _open || !long ? null : 4,
                overflow: _open || !long ? null : TextOverflow.ellipsis,
              ),
            ),
            if (long)
              Transform.translate(
                offset: const Offset(-Space.x3, 0),
                child: TextAction(
                  key: const Key('plan-about'),
                  label: s.ps(_open ? 'showLess' : 'showAll'),
                  onPressed: () => setState(() => _open = !_open),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The weeks that differ, in one row that scrolls sideways and opens on the chosen one.
class _WeekChips extends StatefulWidget {
  const _WeekChips({required this.spans, required this.chosen, required this.onChanged});

  final List<WeekSpan> spans;
  final WeekSpan chosen;
  final ValueChanged<WeekSpan> onChanged;

  @override
  State<_WeekChips> createState() => _WeekChipsState();
}

class _WeekChipsState extends State<_WeekChips> {
  final _scroll = ScrollController();
  final _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _chosen.currentContext;
      if (chip == null || !_scroll.hasClients) return;
      // Only this row moves: `ensureVisible` would scroll the page too.
      _scroll.position.ensureVisible(chip.findRenderObject()!, alignment: 0.5);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SizedBox(
      height: Targets.min,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final (i, span) in widget.spans.indexed) ...[
              if (i > 0) const SizedBox(width: Space.x2),
              KeyedSubtree(
                key: span.first == widget.chosen.first ? _chosen : null,
                child: FittinChip(
                  key: Key('week-${span.first}'),
                  label: spanText(s, span),
                  selected: span.first == widget.chosen.first,
                  onTap: () => widget.onChanged(span),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.number,
    required this.day,
    required this.program,
    required this.onTap,
  });

  final int number;
  final DayView day;
  final ProgramView program;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      key: Key('plan-day-$number'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 40),
                child: Text(s.ps('dayN', {'n': number}), style: type.numberAt(22, color: t.fgDim)),
              ),
              const SizedBox(width: Space.x2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(day.name, style: type.heading),
                    const SizedBox(height: 2),
                    Text(
                      '${s.pn('exCount', day.slots.length)} · '
                      '${s.ps('minutes', {'n': day.minutes})}',
                      style: type.label.copyWith(color: t.fgMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 22, color: t.fgMuted),
            ],
          ),
          const SizedBox(height: Space.x3),
          const PlanDivider(),
          for (final slot in day.slots) _SlotRow(program: program, slot: slot),
        ],
      ),
    );
  }
}

/// An exercise of a day: its name, then each kind of set with where its weight comes from.
class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.program, required this.slot});

  final ProgramView program;
  final SlotView slot;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.only(top: Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(slot.exercise.name, style: type.body.copyWith(fontWeight: FontWeight.w500)),
          for (final line in setLines(s, program, slot))
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(line.load, style: type.label.copyWith(color: t.fgMuted)),
                ),
                const SizedBox(width: Space.x3),
                Text(line.sets, style: type.numInline),
              ],
            ),
        ],
      ),
    );
  }
}

class _Progression extends StatelessWidget {
  const _Progression({required this.program});

  final ProgramView program;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final groups = progression(s, program);
    return FittinCard(
      key: const Key('plan-progression'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, group) in groups.indexed) ...[
            if (i > 0) ...[
              const SizedBox(height: Space.x4),
              const PlanDivider(),
              const SizedBox(height: Space.x4),
            ],
            _GroupTitle(group),
            if (group.steps.isNotEmpty) ...[const SizedBox(height: Space.x2), _Ladder(group.steps)],
            const SizedBox(height: Space.x2),
            for (final move in group.moves) MoveLine(move),
          ],
          const SizedBox(height: Space.x4),
          const PlanDivider(),
          const SizedBox(height: Space.x3),
          Text(cycleText(s, program), style: type.label.copyWith(color: t.fgMuted)),
        ],
      ),
    );
  }
}

/// Who moves this way. A long list opens on a tap, in place.
class _GroupTitle extends StatefulWidget {
  const _GroupTitle(this.group);

  final ProgressGroup group;

  @override
  State<_GroupTitle> createState() => _GroupTitleState();
}

class _GroupTitleState extends State<_GroupTitle> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final group = widget.group;
    final text = Text(group.title(s, all: _open), style: context.type.heading);
    if (!group.isLong) return text;
    return Pressable(
      onTap: () => setState(() => _open = !_open),
      haptic: Haptic.selection,
      overlay: false,
      semanticLabel: group.title(s, all: true),
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min),
        child: Row(
          children: [
            Expanded(child: text),
            const SizedBox(width: Space.x2),
            Icon(
              _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 22,
              color: context.tokens.fgMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// The steps of a ladder: 3 × 5+ › 4 × 3+ › 5 × 2+.
class _Ladder extends StatelessWidget {
  const _Ladder(this.steps);

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.type.numberAt(15, weight: FontWeight.w500, color: t.fg);
    return Wrap(
      spacing: Space.x1,
      runSpacing: Space.x1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (i, step) in steps.indexed)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (i > 0) ...[
                Icon(Icons.chevron_right_rounded, size: 16, color: t.fgFaint),
                const SizedBox(width: Space.x1),
              ],
              Flexible(child: Text(step, style: style)),
            ],
          ),
      ],
    );
  }
}

class _Maxes extends StatelessWidget {
  const _Maxes({required this.program, required this.active});

  final ProgramView program;
  final bool active;

  String _kindTitle(Strings s, MaxKind kind) {
    final text = shortKind(s, kind).trim();
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final (:needed, :optional) = splitMaxes(program);
    if (needed.isEmpty && optional.isEmpty) {
      return FittinCard(
        key: const Key('plan-maxes'),
        child: Text(s.ps('noMaxes'), style: type.body.copyWith(color: t.fgDim)),
      );
    }
    final known = active || needed.any((max) => max.max != null);
    final kinds = <MaxKind>[];
    for (final max in needed) {
      if (!kinds.contains(max.kind)) kinds.add(max.kind);
    }
    return FittinCard(
      key: const Key('plan-maxes'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final kind in kinds) ...[
            Text(kindHelp(s, kind), style: type.label.copyWith(color: t.fgDim)),
            const SizedBox(height: Space.x2),
          ],
          if (!known) ...[
            Text(
              [
                for (final (i, max) in needed.indexed)
                  i == 0 || s.zh ? liftName(max.name) : liftName(max.name).toLowerCase(),
              ].join(s.zh ? '、' : ', '),
              style: type.heading,
            ),
            const SizedBox(height: Space.x1),
            Text(s.ps('maxesAsked'), style: type.label.copyWith(color: t.fgMuted)),
            const SizedBox(height: Space.x3),
          ] else
            for (final max in needed) ...[
              const PlanDivider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.x3),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(liftName(max.name), style: type.heading),
                          // One kind for all is said above.
                          if (kinds.length > 1) ...[
                            const SizedBox(height: 2),
                            Text(
                              _kindTitle(s, max.kind),
                              style: type.label.copyWith(color: t.fgMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.x3),
                    if (max.max != null)
                      BigNum(number(max.max!.value), unit: unitText(max.max!.unit))
                    else
                      Flexible(
                        child: Text(
                          s.ps('maxUnknown'),
                          textAlign: TextAlign.end,
                          style: type.label.copyWith(color: t.fgMuted),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          if (optional.isNotEmpty) ...[
            const PlanDivider(),
            const SizedBox(height: Space.x3),
            Text(
              s.pn('optionalMaxes', optional.length),
              style: type.label.copyWith(color: t.fgMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Edit, share, and Start (or the state of the active plan), on glass over the page.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.active,
    required this.busy,
    required this.onEdit,
    required this.onShare,
    required this.onStart,
    required this.onManage,
  });

  final bool active;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onShare;
  final VoidCallback onStart;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return GlassSurface(
      floating: true,
      borderRadius: BorderRadius.circular(Radii.pill),
      padding: const EdgeInsets.all(Space.x2),
      child: Row(
        children: [
          GlassIconButton(
            key: const Key('plan-edit'),
            icon: Icons.edit_rounded,
            tooltip: s.ps('edit'),
            onPressed: onEdit,
          ),
          const SizedBox(width: Space.x1),
          GlassIconButton(
            key: const Key('plan-share'),
            icon: Icons.ios_share_rounded,
            tooltip: s.ps('share'),
            onPressed: onShare,
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: active
                ? Pressable(
                    key: const Key('plan-manage'),
                    onTap: busy ? null : onManage,
                    haptic: Haptic.selection,
                    borderRadius: BorderRadius.circular(Radii.pill),
                    semanticLabel: '${s.ps('active')}, ${s.ps('manage')}',
                    excludeChildSemantics: true,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: Targets.gym),
                      padding: const EdgeInsets.symmetric(horizontal: Space.x4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(color: t.accent.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: Space.x2),
                          Flexible(
                            child: Text(
                              s.ps('active'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.label.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: t.accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: Space.x1),
                          Icon(Icons.expand_less_rounded, size: 20, color: t.accent),
                        ],
                      ),
                    ),
                  )
                : PrimaryButton(
                    key: const Key('plan-start'),
                    label: s.ps('startPlan'),
                    onPressed: onStart,
                  ),
          ),
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ScreenHeader(back: true, eyebrow: context.s.ps('libTitle'), title: '…', bottom: Space.x5),
      const SkeletonCard(lines: [0.9, 0.7]),
      const SizedBox(height: Space.x8),
      for (var i = 0; i < 3; i++) ...[
        const SkeletonCard(lines: [0.4, 0.9, 0.8, 0.85], height: 190),
        const SizedBox(height: Space.cardGap),
      ],
    ],
  );
}
