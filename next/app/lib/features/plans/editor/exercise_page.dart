/// An exercise of the plan: its sets as a table or as text, how its weight moves, and the
/// few things beside them.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/ids.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../plan_words.dart';
import '../plans_strings.dart';
import '../plans_widgets.dart';
import 'day_page.dart';
import 'drops_sheet.dart';
import 'editor_api.dart';
import 'editor_frame.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'exercise_sheets.dart';
import 'pattern_sheet.dart';
import 'plan_draft.dart';
import 'plan_editor.dart';
import 'plan_text.dart';
import 'rated_sheet.dart';
import 'rules_page.dart';
import 'sets_table.dart';
import 'slot_changes.dart';

class ExercisePage extends StatefulWidget {
  const ExercisePage({
    super.key,
    required this.editor,
    required this.at,
    required this.onProblem,
    this.stage = 0,
    this.group,
  });

  final PlanEditor editor;
  final SlotAt at;
  final ValueChanged<PlanProblem> onProblem;

  /// The step and the row to show first.
  final int stage;
  final int? group;

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  final _scroll = ScrollController();
  final _code = CodeText();
  final _activeRow = GlobalKey();
  late int _stage = widget.stage;
  late SetCursor? _cursor = widget.group == null ? null : SetCursor(widget.group!, SetField.sets);
  bool _text = false;

  /// How the weight moves, and for which exercise that was asked.
  PatternForm? _pattern;
  (SlotForm, TrackForm?)? _askedFor;

  PlanEditor get _editor => widget.editor;
  SlotAt get _at => widget.at;

  @override
  void initState() {
    super.initState();
    _editor.addListener(_askPattern);
    WidgetsBinding.instance.addPostFrameCallback((_) => _askPattern());
  }

  @override
  void dispose() {
    _editor.removeListener(_askPattern);
    _scroll.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _askPattern() async {
    final draft = _editor.draft;
    final slot = draft?.slot(_at);
    if (slot == null) return;
    final asked = (slot, draft!.track(slot.track));
    if (asked == _askedFor) return;
    _askedFor = asked;
    final app = _editor.app;
    final pattern = await app.attempt(() => app.core.pattern(asked.$1, asked.$2));
    if (mounted && asked == _askedFor) setState(() => _pattern = pattern);
  }

  void _setGroups(List<GroupForm> groups) =>
      _editor.change((draft) => withSets(draft, _at, groups, stage: _stage));

  void _moveTo(SetCursor? cursor) {
    final before = _cursor?.group;
    setState(() => _cursor = cursor);
    if (cursor == null || cursor.group == before) return;
    // Above the keys, which take their place in the same frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final active = _activeRow.currentContext;
      if (active == null || !active.mounted) return;
      Scrollable.ensureVisible(
        active,
        alignment: 0.6,
        duration: Motion.of(active, Motion.small),
        curve: Motion.enter,
      );
    });
  }

  List<GroupForm> get _groups => _editor.draft!.groupsOf(_editor.draft!.slot(_at)!, stage: _stage);

  void _dropsOf(int at) => showDropsSheet(
    context,
    group: _groups[at],
    onChanged: (drops) {
      final groups = _groups;
      _setGroups(replaced(groups, at, groups[at].copyWith(drops: drops)));
    },
  );

  void _ratedOf(int at) {
    final draft = _editor.draft!;
    final group = _groups[at];
    showRatedSheet(
      context,
      group: group,
      load: loadLine(_editor.s, draft, draft.slot(_at)!, group.copyWith(rated: () => null)),
      onChanged: (rated) {
        final groups = _groups;
        _setGroups(replaced(groups, at, groups[at].copyWith(rated: () => rated)));
      },
    );
  }

  void _rowOptions(List<GroupForm> groups) {
    final s = _editor.s;
    final at = _cursor!.group;
    final group = groups[at];
    final draft = _editor.draft!;
    final slot = draft.slot(_at)!;
    showRows(
      context,
      title: '${group.sets} × ${repsForm(s, group.reps)}',
      eyebrow: loadLine(s, draft, slot, group),
      rows: [
        RowOf(
          isWork(group) ? Icons.local_fire_department_outlined : Icons.fitness_center_rounded,
          s.es(isWork(group) ? 'toWarmup' : 'toWork'),
          () => _setGroups(
            replaced(
              groups,
              at,
              // A warm-up follows no top set.
              isWork(group)
                  ? group.copyWith(role: const RoleWarmup(), rated: () => null)
                  : group.copyWith(role: const RoleWork()),
            ),
          ),
          key: const Key('row-role'),
          sub: s.es(isWork(group) ? 'toWarmupSub' : 'toWorkSub'),
        ),
        if (canBeRated(groups, at))
          RowOf(
            Icons.speed_rounded,
            s.es('rated'),
            () => _ratedOf(at),
            key: const Key('row-rated'),
            sub: ratedRule(s, group.rated ?? usualRated),
            more: true,
          ),
        RowOf(
          Icons.south_east_rounded,
          s.es('drops'),
          () => _dropsOf(at),
          key: const Key('row-drops'),
          sub: s.es('dropsSub'),
          more: true,
        ),
        RowOf(Icons.control_point_duplicate_rounded, s.es('duplicate'), () {
          _setGroups(inserted(groups, at + 1, [group]));
          _moveTo(SetCursor(at + 1, SetField.sets));
        }, key: const Key('row-copy')),
        if (at > 0)
          RowOf(Icons.arrow_upward_rounded, s.es('moveUp'), () {
            _setGroups(moved(groups, at, at - 1));
            _moveTo(SetCursor(at - 1, SetField.sets));
          }),
        if (at < groups.length - 1)
          RowOf(Icons.arrow_downward_rounded, s.es('moveDown'), () {
            _setGroups(moved(groups, at, at + 1));
            _moveTo(SetCursor(at + 1, SetField.sets));
          }),
        RowOf(
          Icons.delete_outline_rounded,
          s.es('deleteRow'),
          () {
            _moveTo(null);
            _editor.change(
              (draft) => withSets(draft, _at, without(groups, at), stage: _stage),
              undo: s.es('deleted', {'name': '${group.sets} × ${repsForm(s, group.reps)}'}),
            );
          },
          key: const Key('row-delete'),
          danger: true,
        ),
      ],
    );
  }

  Future<void> _changePattern() async {
    final s = _editor.s;
    final draft = _editor.draft!;
    final slot = draft.slot(_at)!;
    final choice = await showPatternSheet(
      context,
      name: slot.name.text,
      now: _pattern,
      unit: _editor.app.unit,
    );
    if (choice == null || !mounted) return;
    if (choice.ownRules) {
      if (slot.track == null) await _apply(const PatternFormStay());
      if (mounted) _openRules();
      return;
    }
    if (choice.pattern == _pattern) return;
    await _apply(choice.pattern!, undo: s.es('patternChanged'));
  }

  Future<void> _apply(PatternForm pattern, {String? undo}) async {
    final app = _editor.app;
    final slot = _editor.draft!.slot(_at)!;
    final done = await app.attempt(
      () => app.core.applyPattern(
        slot,
        _editor.draft!.track(slot.track),
        pattern,
        newTrack: 'track-${newId()}',
      ),
    );
    if (done == null || !mounted) return;
    setState(() {
      _stage = 0;
      _cursor = null;
    });
    _editor.change((draft) {
      var now = done.track == null ? draft : draft.withSteps(done.track!);
      now = now.withSlot(_at, (_) => done.slot).tidied();
      // Percentages need a max to be of.
      return withSets(now, _at, now.groupsOf(done.slot));
    }, undo: undo);
  }

  void _openRules() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RulesPage(editor: _editor, at: _at),
    ),
  );

  /// The sets of this exercise alone: a ladder with a working weight of its own, or its own
  /// sets on the same working weight.
  void _onlyHere() {
    final s = _editor.s;
    _editor.change((draft) {
      final slot = draft.slot(_at)!;
      final track = draft.track(slot.track)!;
      if (track.stages.length == 1) {
        return draft.withSlot(_at, (slot) => slot.copyWith(groups: track.stages.single.groups));
      }
      final own = track.copyWith(id: 'track-${newId()}');
      return draft.withTrack(own).withSlot(_at, (slot) => slot.copyWith(track: () => own.id));
    }, undo: s.es('nowOnlyHere'));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _editor,
    builder: (context, _) {
      final draft = _editor.draft;
      final slot = draft?.slot(_at);
      if (draft == null || slot == null) return const PlaceIsGone();
      return _page(context, draft, slot);
    },
  );

  Widget _page(BuildContext context, PlanDraft draft, SlotForm slot) {
    final s = context.s;
    final track = draft.track(slot.track);
    final ladder = draft.takesFromTrack(slot);
    final tables = ladder ? PlanDraft.tables(track!) : const [0];
    if (!tables.contains(_stage)) {
      _stage = tables.lastWhere((first) => first <= _stage, orElse: () => tables.first);
    }
    final groups = draft.groupsOf(slot, stage: _stage);
    if (_cursor case final cursor? when cursor.group >= groups.length) _cursor = null;
    final problems = [..._editor.shownProblems.where((one) => one.slot == _at)];
    final here = problems.where((one) => (one.place.stage ?? _stage) == _stage);
    final sharing = draft.sharing(_at).length;
    final day = draft.day(_at.day)!;
    return EditorPage(
      editor: _editor,
      controller: _scroll,
      crumbs: [
        Crumb(s.es('plan'), () => _up(2), icon: Icons.layers_outlined),
        Crumb(runText(s, draft, _at.run, kind: false), () => _up(2)),
        Crumb(dayName(s, day, _at.day.day), () => _up(1)),
      ],
      slivers: [
        inPage(_Name(name: slot.name.text, onTap: () => replaceExercise(context, _editor, _at))),
        const SliverToBoxAdapter(child: SizedBox(height: Space.x3)),
        if (tables.length > 1)
          inPage(
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x3),
              child: _Steps(
                labels: [
                  for (final first in tables)
                    setsName(s, draft, slot, track!.stages[first].groups) ??
                        stageText(track.stages[first].name.text),
                ],
                chosen: tables.indexOf(_stage),
                onChosen: (step) => setState(() {
                  _stage = tables[step];
                  _cursor = null;
                }),
              ),
            ),
          ),
        inPage(
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: FittinSegmented<bool>(
              key: const Key('sets-as'),
              value: _text,
              options: [(false, s.es('asTable')), (true, s.es('asText'))],
              onChanged: (text) => setState(() {
                _text = text;
                _cursor = null;
              }),
            ),
          ),
        ),
        if (sharing > 0) inPage(_Shared(places: sharing, onOnlyHere: _onlyHere)),
        if (_text)
          inPage(
            PlanText<List<GroupForm>>(
              key: ValueKey('sets-text-$_stage'),
              controller: _code,
              value: groups,
              write: _editor.app.core.setsText,
              read: _editor.app.core.readSets,
              onRead: _setGroups,
              says: (groups) => _says(s, groups),
              hint: '3x5 85%',
            ),
          )
        else ...[
          inPage(
            SetsTable(
              draft: draft,
              slot: slot,
              groups: groups,
              cursor: _cursor,
              wrong: {for (final one in here) ?one.place.group},
              activeRow: _activeRow,
              onCell: _moveTo,
              onDrops: _dropsOf,
              onRated: _ratedOf,
              onMore: () {
                _setGroups(withMoreSets(groups));
                _moveTo(SetCursor(groups.length, SetField.sets));
              },
              onWarmup: () {
                _setGroups(withWarmup(groups));
                _moveTo(
                  SetCursor(
                    groups.lastIndexWhere((group) => group.role is RoleWarmup) + 1,
                    SetField.sets,
                  ),
                );
              },
            ),
          ),
        ],
        for (final problem in here)
          inPage(
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: ProblemLine(problems: [problem], onTap: _show),
            ),
          ),
        if (!_text) ...[
          inPage(
            SectionLabel(
              s.es('moves'),
              link: s.es('change'),
              onLink: _changePattern,
              top: Space.x6,
            ),
          ),
          inPage(_moves(context, draft, slot, track)),
          const SliverToBoxAdapter(child: SizedBox(height: Space.cardGap)),
          inPage(ExerciseRows(editor: _editor, at: _at)),
        ],
      ],
      dock: _text
          ? TextKeys(controller: _code)
          : _cursor == null
          ? null
          : SetKeys(
              draft: draft,
              slot: slot,
              groups: groups,
              cursor: _cursor!,
              unit: context.app.unit,
              onGroup: (group) {
                _setGroups(replaced(_groups, _cursor!.group, group));
              },
              onCursor: _moveTo,
              onOptions: () => _rowOptions(groups),
            ),
    );
  }

  /// "5 sets · 2 warm-up sets".
  String _says(Strings s, List<GroupForm> groups) {
    final warm = countSets(groups.where((group) => !isWork(group)));
    return [
      s.en('nSets', countSets(groups.where(isWork))),
      if (warm > 0) s.pn('warmups', warm),
    ].join(' · ');
  }

  void _show(PlanProblem problem) {
    if (problem.place.rule != null) return _openRules();
    if (problem.place.group case final group?) {
      setState(() => _text = false);
      _moveTo(SetCursor(group, SetField.sets));
    }
  }

  Widget _moves(BuildContext context, PlanDraft draft, SlotForm slot, TrackForm? track) {
    final s = context.s;
    final pattern = _pattern;
    final own = _editor.view?.tracks.where((one) => one.id == slot.track).firstOrNull;
    final moves = pattern != null
        ? patternMoves(s, pattern)
        : own == null
        ? const <Move>[]
        : trackMoves(s, own);
    return FittinCard(
      key: const Key('pattern-card'),
      onTap: pattern == null && track != null ? _openRules : _changePattern,
      padding: const EdgeInsets.fromLTRB(Space.card, Space.x3, Space.card, Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (moves.isEmpty) MoveLine(Move(MoveKind.note, s.ps('noRules'))),
          for (final move in moves) MoveLine(move),
        ],
      ),
    );
  }

  void _up(int levels) {
    final navigator = Navigator.of(context);
    for (var i = 0; i < levels; i++) {
      navigator.pop();
    }
  }
}

/// The name of the exercise. A tap chooses another one.
class _Name extends StatelessWidget {
  const _Name({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      key: const Key('exercise-name'),
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      semanticLabel: '$name, ${context.s.es('replace')}',
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min),
        child: Row(
          children: [
            Expanded(child: Text(name, style: context.type.display)),
            const SizedBox(width: Space.x2),
            Icon(Icons.swap_horiz_rounded, size: 22, color: t.fgFaint),
          ],
        ),
      ),
    );
  }
}

/// The steps of a ladder: which one's sets are in the table.
class _Steps extends StatelessWidget {
  const _Steps({required this.labels, required this.chosen, required this.onChosen});

  final List<String> labels;
  final int chosen;
  final ValueChanged<int> onChosen;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      height: Targets.min,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          for (final (i, label) in labels.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.arrow_forward_rounded, size: 14, color: t.fgFaint),
              ),
            FittinChip(
              key: Key('step-${i + 1}'),
              label: label,
              number: true,
              selected: i == chosen,
              onTap: () => onChosen(i),
            ),
          ],
        ],
      ),
    );
  }
}

/// These sets belong to more exercises of the plan than this one.
class _Shared extends StatelessWidget {
  const _Shared({required this.places, required this.onOnlyHere});

  final int places;
  final VoidCallback onOnlyHere;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s.en('sharedSets', places),
              style: context.type.label.copyWith(color: context.tokens.fgMuted),
            ),
          ),
          TextAction(key: const Key('only-here'), label: s.es('onlyHere'), onPressed: onOnlyHere),
        ],
      ),
    );
  }
}
