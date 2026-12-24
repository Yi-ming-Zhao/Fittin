/// A plan's own page: what it is, every week and day in plain words, how its weights move
/// and which maxes it needs, with Start at the bottom (1.6 `_PlanDetailScreen`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plan_day_screen.dart';
import 'plan_start.dart';
import 'plan_words.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';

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
                ),
                if (run != null) ...[
                  ActiveMark(
                    run.finished
                        ? s.ps('activeDone')
                        : s.ps('activeNow', {'i': now, 'n': program.program.weeks}),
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
            for (final move in group.moves)
              Padding(
                padding: const EdgeInsets.only(top: Space.x1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Icon(_icon(move.kind), size: 16, color: t.fgMuted),
                    ),
                    const SizedBox(width: Space.x2),
                    Expanded(
                      child: Text(move.text, style: type.body.copyWith(color: t.fgDim)),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: Space.x4),
          const PlanDivider(),
          const SizedBox(height: Space.x3),
          Text(cycleText(s, program), style: type.label.copyWith(color: t.fgMuted)),
        ],
      ),
    );
  }

  static IconData _icon(MoveKind kind) => switch (kind) {
    MoveKind.up => Icons.north_east_rounded,
    MoveKind.step => Icons.east_rounded,
    MoveKind.reset => Icons.replay_rounded,
    MoveKind.note => Icons.remove_rounded,
  };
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
    required this.onStart,
    required this.onManage,
  });

  final bool active;
  final bool busy;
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
            onPressed: () => showLater(
              context,
              title: s.ps('edit'),
              body: s.ps('laterEditBody'),
              icon: Icons.edit_rounded,
            ),
          ),
          const SizedBox(width: Space.x1),
          GlassIconButton(
            key: const Key('plan-share'),
            icon: Icons.ios_share_rounded,
            tooltip: s.ps('share'),
            onPressed: () => showLater(
              context,
              title: s.ps('share'),
              body: s.ps('laterShareBody'),
              icon: Icons.qr_code_rounded,
            ),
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
