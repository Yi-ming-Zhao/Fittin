/// The plan editor's first page: the name of the plan, its weeks, the days of one week,
/// and what holds for the whole plan. Days, exercises and sets each have a page of their
/// own under it (1.6 had one long form, `plan_editor_screen.dart`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'editor/day_page.dart';
import 'editor/editor_frame.dart';
import 'editor/editor_strings.dart';
import 'editor/editor_words.dart';
import 'editor/exercise_page.dart';
import 'editor/maxes_page.dart';
import 'editor/plan_compare.dart';
import 'editor/plan_draft.dart';
import 'editor/plan_editor.dart';
import 'editor/week_sheet.dart';
import 'plan_detail_screen.dart';
import 'plan_share_sheet.dart';
import 'plans_strings.dart';

/// Opens the editor of a program, or of a new one without [program].
Future<void> openPlanEditor(BuildContext context, {ProgramCard? program}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: PlanEditorScreen.route),
        builder: (_) => PlanEditorScreen(program: program),
      ),
    );

class PlanEditorScreen extends StatefulWidget {
  const PlanEditorScreen({super.key, this.program});

  /// The name of its route, for going back to it from the pages under it.
  static const route = 'plan-editor';

  final ProgramCard? program;

  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  late final PlanEditor _editor;
  RunAt _at = const RunAt(0, 0);

  bool get _copies => widget.program != null && (widget.program!.builtin || widget.program!.active);

  @override
  void initState() {
    super.initState();
    _editor = PlanEditor(context.appRead, id: widget.program?.id, copies: _copies);
    _load();
  }

  Future<void> _load() async {
    await _editor.load();
    if (!mounted || !_editor.wasKept) return;
    if (_editor.stale) return _stale();
    final s = _editor.s;
    _editor.app.say(s.es('wasKept'), action: s.es('startOver'), onAction: _editor.startOver);
  }

  /// Saved elsewhere since the draft was begun: the lifter compares, and nothing is written
  /// over or thrown away without a yes.
  Future<void> _stale() async {
    final saved = await _editor.readSaved();
    if (saved == null || !mounted) return;
    final choice = await showStale(context, _editor.draft!, saved);
    if (!mounted) return;
    switch (choice) {
      case StaleChoice.copy:
        await _save(asCopy: true);
      case StaleChoice.reload:
        await _drop();
      case null:
        break;
    }
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  // ---- Going places ----

  Future<void> _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _openDay(DayAt at) => _push(DayPage(editor: _editor, at: at, onProblem: _goTo));

  /// Opens the place of a problem, from whatever page of the editor is open.
  void _goTo(PlanProblem problem) {
    Navigator.of(context).popUntil((route) => route.settings.name == PlanEditorScreen.route);
    if (problem.run != null) setState(() => _at = problem.run!);
    if (problem.isMax) {
      _push(MaxesPage(editor: _editor));
    } else if (problem.slot != null) {
      _openDay(problem.day!);
      _push(
        ExercisePage(
          editor: _editor,
          at: problem.slot!,
          onProblem: _goTo,
          stage: problem.place.stage ?? 0,
          group: problem.place.group,
        ),
      );
    } else if (problem.day != null) {
      _openDay(problem.day!);
    }
  }

  void _menu() {
    final s = _editor.s;
    showRows(
      context,
      title: _editor.draft!.base.name.text.trim().isEmpty
          ? s.ps('newPlan')
          : _editor.draft!.base.name.text.trim(),
      eyebrow: s.ps(_editor.isNew ? 'newPlan' : 'edit'),
      rows: [
        RowOf(
          Icons.ios_share_rounded,
          s.es('shareDraft'),
          () => showPlanShare(
            context,
            name: _editor.draft!.base.name.text.trim(),
            form: _editor.draft!.form,
          ),
          key: const Key('editor-share'),
          more: true,
        ),
        if (!_editor.isNew && !_copies)
          RowOf(
            Icons.file_copy_outlined,
            s.es('saveAsCopy'),
            () => _save(asCopy: true),
            key: const Key('editor-save-copy'),
          ),
        if (_editor.canRedo)
          RowOf(Icons.redo_rounded, s.es('redo'), _editor.redo, key: const Key('editor-redo')),
        if (_editor.canUndo || _editor.canRedo)
          RowOf(
            Icons.history_rounded,
            s.es('history'),
            () => showSteps(context, _editor),
            key: const Key('editor-history'),
            sub: s.es('historySub'),
            more: true,
          ),
        if (_editor.changed)
          RowOf(
            Icons.replay_rounded,
            s.es('dropChanges'),
            _drop,
            key: const Key('editor-drop'),
            sub: s.es(_editor.isNew ? 'dropChangesNew' : 'dropChangesSub'),
            danger: true,
          ),
      ],
    );
  }

  Future<void> _drop() async {
    await _editor.startOver();
    if (!mounted) return;
    setState(() => _at = const RunAt(0, 0));
    final s = _editor.s;
    _editor.app.say(s.es('dropped'), action: s.es('undo'), onAction: _editor.undo);
  }

  Future<void> _save({bool asCopy = false}) async {
    final app = _editor.app;
    final s = _editor.s;
    if (_editor.problems.isNotEmpty) {
      setState(() => _editor.strict = true);
      _goTo(_editor.problems.first);
      return;
    }
    final saved = await _editor.save(
      asCopy: asCopy,
      retry: again(() => _save(asCopy: asCopy)),
    );
    if (!mounted) return;
    if (_editor.newer) {
      return _stale();
    }
    if (saved == null) {
      if (_editor.problems.isNotEmpty) _goTo(_editor.problems.first);
      return;
    }
    final navigator = Navigator.of(context);
    await app.refreshHome();
    // To the page of what was saved: the one this was opened from, or that of the new plan.
    if (saved.copied) {
      navigator.popUntil((route) => route.isFirst);
      app.openTab('plans');
      navigator.push(MaterialPageRoute<void>(builder: (_) => PlanDetailScreen(id: saved.id)));
    } else {
      navigator.pop();
    }
    app.say(
      s.es(
        !saved.copied
            ? 'savedHere'
            : _editor.isNew
            ? 'savedNew'
            : 'savedCopy',
        {'name': saved.name},
      ),
    );
  }

  // ---- Changes of this page ----

  void _addDay() {
    final s = _editor.s;
    final days = _editor.draft!.run(_at)!.week.days;
    final day = DayForm(name: typedText(s.es('dayN', {'n': days.length + 1})), slots: const []);
    _editor.change((draft) => draft.withDays(_at, (days) => [...days, day]));
    _openDay(_at.day(days.length));
  }

  void _addWeek() {
    final draft = _editor.draft!;
    final block = draft.blocks[_at.block];
    // The new week starts as a copy of the last one of the block.
    final last = block.runs.last;
    final week = last.week.copyWith(name: typedText(''), kind: const WeekKindNormal());
    _editor.change(
      (draft) => draft.withBlock(
        _at.block,
        (block) => block.copyWith(
          runs: [
            ...block.runs,
            WeekRun(week, [week.name]),
          ],
        ),
      ),
    );
    setState(() => _at = RunAt(_at.block, block.runs.length));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _editor,
    builder: (context, _) {
      final s = context.s;
      final draft = _editor.draft;
      final eyebrow = s.ps(_editor.isNew ? 'newPlan' : 'edit');
      if (draft == null) {
        final failure = _editor.failure;
        return PageScaffold(
          layout: PageLayout.detail,
          children: [
            ScreenHeader(
              back: true,
              eyebrow: eyebrow,
              title: widget.program?.name ?? s.es('nameHint'),
            ),
            if (failure != null)
              FittinCard(
                child: ErrorState(
                  title: s.ps('errPlan'),
                  body: failureText(s, failure),
                  onRetry: _load,
                ),
              )
            else
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(height: Space.cardGap),
                const SkeletonCard(lines: [0.5, 0.8], height: 84),
              ],
          ],
        );
      }
      if (draft.run(_at) == null) _at = const RunAt(0, 0);
      return _page(context, draft, eyebrow);
    },
  );

  Widget _page(BuildContext context, PlanDraft draft, String eyebrow) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final days = draft.run(_at)!.week.days;
    final problems = _editor.shownProblems;
    final noName = problems.any((one) => one.fault is ProgramFaultNoName && _isWhole(one));
    return EditorPage(
      editor: _editor,
      eyebrow: eyebrow,
      menu: _menu,
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: Space.x2)),
        inPage(
          NameField(
            key: const Key('plan-name'),
            text: draft.base.name.text,
            hint: s.es('nameHint'),
            wrong: noName,
            onChanged: (text) => _editor.change(
              (draft) =>
                  draft.withBase((base) => base.copyWith(name: base.name.copyWith(text: text))),
            ),
          ),
        ),
        if (_copies)
          inPage(
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.file_copy_outlined, size: 16, color: t.fgMuted),
                  ),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Text(
                      s.es(widget.program!.builtin ? 'copiesBuiltin' : 'copiesActive'),
                      style: type.label.copyWith(color: t.fgMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        inPage(SectionLabel(s.es('weeks'))),
        inPage(
          _WeekChips(
            draft: draft,
            chosen: _at,
            onChosen: (at) => setState(() => _at = at),
            onAdd: _addWeek,
          ),
        ),
        inPage(
          _WeekLine(
            draft: draft,
            at: _at,
            onOptions: () async {
              final at = await showWeekSheet(context, _editor, _at);
              if (at != null && mounted) setState(() => _at = at);
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.x2)),
        DragList(
          count: days.length,
          itemKey: (i) => ValueKey('${_at.block}/${_at.run}/$i'),
          onMove: (from, to) =>
              _editor.change((draft) => draft.withDays(_at, (days) => moved(days, from, to))),
          builder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: Space.cardGap),
            child: _DayCard(
              number: i + 1,
              name: dayName(s, days[i], i),
              exercises: [for (final slot in days[i].slots) slot.name.text],
              problems: problems.where((one) => one.day == _at.day(i)).length,
              onTap: () => _openDay(_at.day(i)),
              grip: CardGrip(
                key: Key('day-grip-${i + 1}'),
                index: i,
                label: dayName(s, days[i], i),
                onTap: () => showDayOptions(context, _editor, _at.day(i)),
              ),
            ),
          ),
        ),
        inPage(AddCard(key: const Key('add-day'), label: s.es('addDay'), onTap: _addDay)),
        inPage(SectionLabel(s.es('wholePlan'))),
        inPage(_whole(context, draft)),
      ],
      dock: _dock(context, problems),
    );
  }

  static bool _isWhole(PlanProblem problem) =>
      problem.run == null && problem.slot == null && !problem.isMax;

  Widget _whole(BuildContext context, PlanDraft draft) {
    final s = context.s;
    final own = [...draft.base.lifts.where((lift) => lift.max is LiftMaxFormOwn)];
    final about = draft.base.description.text.trim();
    return RowGroup(
      children: [
        SettingsRow(
          key: const Key('plan-description'),
          icon: Icons.notes_rounded,
          label: s.es('about'),
          sub: about.isEmpty
              ? s.es('aboutNone')
              : about.length > 90
              ? '${about.substring(0, 90).trimRight()}…'
              : about,
          onTap: () async {
            final text = await showTextSheet(
              context,
              title: s.es('about'),
              eyebrow: draft.base.name.text,
              text: about,
              hint: s.es('aboutHint'),
            );
            if (text == null) return;
            _editor.change(
              (draft) => draft.withBase(
                (base) => base.copyWith(description: base.description.copyWith(text: text)),
              ),
            );
          },
        ),
        SettingsRow(
          key: const Key('plan-maxes-row'),
          icon: Icons.fitness_center_rounded,
          label: s.es('maxes'),
          sub: own.isEmpty
              ? s.es('maxesNone')
              : s.es(own.length > 3 ? 'maxesAreMore' : 'maxesAre', {
                  'names': own.take(3).map((lift) => liftName(lift.name.text)).join(s.ps('names')),
                  'more': own.length - 3,
                }),
          onTap: () => _push(MaxesPage(editor: _editor)),
        ),
        SettingsRow(
          key: const Key('plan-end'),
          icon: Icons.repeat_rounded,
          label: s.es('atEnd'),
          sub: s.es(draft.base.repeats ? 'atEndRepeats' : 'atEndStops'),
          trailing: Switch(
            value: draft.base.repeats,
            onChanged: (repeats) => _editor.change(
              (draft) => draft.withBase((base) => base.copyWith(repeats: repeats)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dock(BuildContext context, List<PlanProblem> problems) {
    final s = context.s;
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final can = _editor.changed || (_editor.isNew && _editor.draft != null);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 0, side, Space.x4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: hairline(context), color: t.borderSubtle),
          if (problems.isEmpty)
            const SizedBox(height: Space.x3)
          else
            ProblemLine(problems: problems, onTap: _goTo),
          PrimaryButton(
            key: const Key('editor-save'),
            label: s.es(
              _editor.isNew
                  ? 'saveNew'
                  : _copies
                  ? 'saveAsCopy'
                  : 'saveHere',
            ),
            loading: _editor.saving,
            onPressed: can ? _save : null,
          ),
        ],
      ),
    );
  }
}

/// The weeks, equal ones together, in a row that scrolls sideways.
class _WeekChips extends StatelessWidget {
  const _WeekChips({
    required this.draft,
    required this.chosen,
    required this.onChosen,
    required this.onAdd,
  });

  final PlanDraft draft;
  final RunAt chosen;
  final ValueChanged<RunAt> onChosen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return SizedBox(
      height: Targets.min,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          for (final at in draft.runs) ...[
            if (at.run == 0 && at.block > 0)
              Center(
                child: Container(
                  width: hairline(context),
                  height: Space.x5,
                  margin: const EdgeInsets.only(right: Space.x2),
                  color: t.borderHi,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: Space.x2),
              child: FittinChip(
                key: Key('run-${draft.firstWeek(at)}'),
                label: runText(s, draft, at),
                selected: at == chosen,
                onTap: () => onChosen(at),
              ),
            ),
          ],
          Pressable(
            key: const Key('add-week'),
            onTap: onAdd,
            haptic: Haptic.selection,
            overlay: false,
            pressedScale: 0.92,
            tooltip: s.es('addWeek'),
            semanticLabel: s.es('addWeek'),
            excludeChildSemantics: true,
            child: SizedBox.square(
              dimension: Targets.min,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.fg.withValues(alpha: t.isDark ? 0.06 : 0.045),
                  ),
                  child: Icon(Icons.add_rounded, size: 20, color: t.fgDim),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What is said of the chosen weeks, and the way to their options.
class _WeekLine extends StatelessWidget {
  const _WeekLine({required this.draft, required this.at, required this.onOptions});

  final PlanDraft draft;
  final RunAt at;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final run = draft.run(at)!;
    final block = draft.blocks.length > 1 ? blockText(s, draft, at.block) : null;
    final name = run.times == 1 ? run.names.first.text.trim() : '';
    final text = [
      ?block,
      if (name.isNotEmpty) name,
      run.times > 1 ? s.es('sameWeeks', {'n': run.times}) : s.en('daysIn', run.week.days.length),
    ].join(' · ');
    return Row(
      children: [
        Expanded(
          child: Text(text, style: context.type.label.copyWith(color: t.fgMuted)),
        ),
        const SizedBox(width: Space.x2),
        Pressable(
          key: const Key('week-options'),
          onTap: onOptions,
          haptic: Haptic.selection,
          overlay: false,
          tooltip: s.es('weekOptions'),
          semanticLabel: s.es('weekOptions'),
          excludeChildSemantics: true,
          child: SizedBox.square(
            dimension: Targets.min,
            child: Icon(Icons.tune_rounded, size: 22, color: t.fgDim),
          ),
        ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.number,
    required this.name,
    required this.exercises,
    required this.problems,
    required this.onTap,
    required this.grip,
  });

  final int number;
  final String name;
  final List<String> exercises;
  final int problems;
  final VoidCallback onTap;
  final Widget grip;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      key: Key('day-card-$number'),
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Space.card, Space.x3, Space.x1, Space.x3),
      child: Row(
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
                Text(name, style: type.heading),
                const SizedBox(height: 2),
                Text(
                  exercises.isEmpty ? s.es('dayEmpty') : exercises.join(s.ps('names')),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(color: t.fgMuted),
                ),
                if (problems > 0)
                  Text(s.en('toFix', problems), style: type.label.copyWith(color: t.warning)),
              ],
            ),
          ),
          grip,
        ],
      ),
    );
  }
}
