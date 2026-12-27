/// The exercise library as a list to find something in: search in both languages, by
/// equipment and by muscle. The library page opens what is tapped; a picker marks it.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../app/strings.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'exercise_words.dart';
import 'finder_strings.dart';

class ExerciseFinder extends StatefulWidget {
  const ExerciseFinder({
    super.key,
    this.header,
    required this.onTap,
    this.chosen,
    this.equipment,
    this.insteadOf,
    this.onNew,
    this.version = 0,
  });

  /// Scrolls away above the search.
  final Widget? header;
  final ValueChanged<ExerciseCard> onTap;

  /// Choosing: these are marked. Those chosen from the start stand first while nothing is
  /// searched; the others stay where they were tapped.
  final List<ExerciseName>? chosen;

  /// The filter it opens with.
  final EquipmentKind? equipment;

  /// The exercise that is replaced: it is not listed, and those like it stand first while
  /// nothing is searched.
  final String? insteadOf;

  /// Makes an exercise with a name that no exercise has.
  final ValueChanged<String>? onNew;

  /// Another number reads the list again: something in it was changed.
  final int version;

  @override
  State<ExerciseFinder> createState() => _ExerciseFinderState();
}

class _ExerciseFinderState extends State<ExerciseFinder> {
  final _search = TextEditingController();
  late EquipmentKind? _equipment = widget.equipment;
  Muscle? _muscle;
  bool _own = false;
  late final _chosenBefore = {for (final one in widget.chosen ?? const <ExerciseName>[]) one.id};
  List<ExerciseCard>? _found;
  Failure? _failure;

  /// The words [_found] is the answer to.
  String _answered = '';

  /// Like [ExerciseFinder.insteadOf], the nearest first.
  List<ExerciseCard> _similar = const [];

  /// Whether the lifter has any of their own: the filter for them is only there then.
  bool _hasOwn = false;
  Timer? _wait;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void didUpdateWidget(ExerciseFinder old) {
    super.didUpdateWidget(old);
    if (old.version != widget.version) _find();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _typed() {
    setState(() {});
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 150), _find);
  }

  Future<void> _find() async {
    final app = context.appRead;
    final asked = ++_asked;
    final text = _search.text.trim();
    final instead = widget.insteadOf;
    var similar = _similar;
    final read = await app.attempt<(List<ExerciseCard>?, Failure?)>(() async {
      try {
        if (instead != null && similar.isEmpty) {
          final groups = await app.core.choices(insteadOf: instead);
          similar = [
            for (final Choices(:group, :exercises) in groups)
              if (group is ChoiceGroupSimilar) ...exercises,
          ];
        }
        final found = await app.core.exercises(text, equipment: _equipment, muscle: _muscle);
        return ([...found.where((card) => card.id != instead)], null);
      } on CoreFailed catch (error) {
        return (null, error.failure);
      }
    });
    if (read == null || !mounted || asked != _asked) return;
    setState(() {
      final (found, failure) = read;
      _failure = failure;
      if (found == null) return;
      _found = found;
      _answered = text;
      _similar = similar;
      _hasOwn = _hasOwn || found.any((card) => card.own);
    });
  }

  Future<void> _chooseEquipment() async {
    final picked = await showFittinSheet<(EquipmentKind?,)>(
      context,
      title: context.appRead.s.fs('equipment'),
      builder: (_) => _EquipmentChoice(chosen: _equipment),
    );
    if (picked == null || !mounted) return;
    setState(() => _equipment = picked.$1);
    await _find();
  }

  Future<void> _chooseMuscle() async {
    final picked = await showFittinSheet<(Muscle?,)>(
      context,
      title: context.appRead.s.fs('muscle'),
      builder: (_) => _MuscleChoice(chosen: _muscle),
    );
    if (picked == null || !mounted) return;
    setState(() => _muscle = picked.$1);
    await _find();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final typed = _search.text.trim();
    final failure = _failure;
    final found = _own ? _found?.where((card) => card.own).toList() : _found;
    // Offered once the answer to these very words is there and no exercise is called so.
    final onNew = widget.onNew;
    final unknown =
        onNew != null &&
        typed.isNotEmpty &&
        typed == _answered &&
        (found ?? const []).every((card) => card.name.toLowerCase() != typed.toLowerCase());
    final Widget list;
    if (failure != null) {
      list = _one(
        FittinCard(
          child: ErrorState(
            title: s.fs('errExercises'),
            body: failureText(s, failure),
            onRetry: _find,
          ),
        ),
      );
    } else if (found == null) {
      list = _one(const _LoadingRows());
    } else if (found.isEmpty) {
      list = _one(
        FittinCard(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: typed.isEmpty ? s.fs('noneHere') : s.fs('noneCalled', {'name': typed}),
            body: s.fs('noneBody'),
            action: unknown ? s.fs('addIt') : null,
            onAction: unknown ? () => onNew(typed) : null,
          ),
        ),
      );
    } else {
      list = _groups(
        s,
        found,
        typed: typed.isNotEmpty,
        end: unknown
            ? Padding(
                padding: const EdgeInsets.only(top: Space.x4),
                child: SecondaryButton(
                  key: const Key('add-own'),
                  icon: Icons.add_rounded,
                  label: s.fs('addNamed', {'name': typed}),
                  onPressed: () => onNew(typed),
                ),
              )
            : null,
      );
    }
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, Space.x5, side, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?widget.header,
                TextField(
                  key: const Key('exercise-search'),
                  controller: _search,
                  style: context.type.body,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => _typed(),
                  decoration: InputDecoration(
                    hintText: s.fs('search'),
                    prefixIcon: Icon(Icons.search_rounded, color: t.fgMuted),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.fs('clear'),
                            icon: Icon(Icons.close_rounded, size: 20, color: t.fgMuted),
                            onPressed: () {
                              _search.clear();
                              _typed();
                            },
                          ),
                  ),
                ),
                const SizedBox(height: Space.x1),
                Wrap(
                  spacing: Space.x2,
                  children: [
                    FittinChip(
                      key: const Key('filter-equipment'),
                      label: _equipment == null ? s.fs('equipment') : s.equipment(_equipment),
                      icon: Icons.expand_more_rounded,
                      selected: _equipment != null,
                      onTap: _chooseEquipment,
                    ),
                    FittinChip(
                      key: const Key('filter-muscle'),
                      label: _muscle == null ? s.fs('muscle') : s.muscle(_muscle!),
                      icon: Icons.expand_more_rounded,
                      selected: _muscle != null,
                      onTap: _chooseMuscle,
                    ),
                    if (_hasOwn)
                      FittinChip(
                        key: const Key('filter-own'),
                        label: s.fs('own'),
                        selected: _own,
                        onTap: () => setState(() => _own = !_own),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 0, side, Space.x8 + ShellInsets.bottomOf(context)),
          sliver: list,
        ),
      ],
    );
  }

  Widget _one(Widget child) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.only(top: Space.x3),
      child: child,
    ),
  );

  /// While nothing is searched: the chosen ones or those like the one replaced, those done
  /// lately, then all others by name. A search has one list, the best first. [end] stands
  /// under it.
  Widget _groups(Strings s, List<ExerciseCard> found, {required bool typed, Widget? end}) {
    final chosen = widget.chosen;
    final listed = {for (final card in found) card.id};
    final similar = [
      if (!typed)
        for (final card in _similar)
          if (listed.contains(card.id)) card,
    ];
    final like = {for (final card in similar) card.id};
    final marked = {for (final one in chosen ?? const <ExerciseName>[]) one.id};
    final first = [
      if (!typed)
        for (final card in found)
          if (_chosenBefore.contains(card.id)) card,
    ];
    final lately = [
      if (!typed)
        for (final card in found)
          if (card.lastAt != null && !_chosenBefore.contains(card.id) && !like.contains(card.id))
            card,
    ];
    final others = [
      for (final card in found)
        if (typed ||
            !(_chosenBefore.contains(card.id) || like.contains(card.id) || card.lastAt != null))
          card,
    ];
    return SliverMainAxisGroup(
      slivers: [
        for (final (title, cards) in [
          (s.fs('chosen'), first),
          (s.fs('similar'), similar),
          (s.fs('lately'), lately),
          (typed ? s.fs('found') : s.fs('allByName'), others),
        ])
          if (cards.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: SectionLabel(title, trailing: '${cards.length}', top: Space.x5),
            ),
            _Group(cards: cards, marked: chosen == null ? null : marked, onTap: widget.onTap),
          ],
        if (end != null) SliverToBoxAdapter(child: end),
      ],
    );
  }
}

/// One card of rows, of which only those on the screen are built.
class _Group extends StatelessWidget {
  const _Group({required this.cards, required this.marked, required this.onTap});

  final List<ExerciseCard> cards;
  final Set<String>? marked;
  final ValueChanged<ExerciseCard> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedSliver(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: t.cardHairline, width: hairline(context)),
      ),
      sliver: SliverList.builder(
        itemCount: cards.length,
        itemBuilder: (context, i) => ExerciseRow(
          key: Key('exercise-${cards[i].id}'),
          card: cards[i],
          marked: marked?.contains(cards[i].id),
          first: i == 0,
          last: i == cards.length - 1,
          onTap: () => onTap(cards[i]),
        ),
      ),
    );
  }
}

class ExerciseRow extends StatelessWidget {
  const ExerciseRow({
    super.key,
    required this.card,
    this.marked,
    this.first = true,
    this.last = true,
    required this.onTap,
  });

  final ExerciseCard card;

  /// Whether it is chosen; null when nothing is being chosen.
  final bool? marked;
  final bool first, last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final marked = this.marked;
    final about = [
      if (card.own) s.fs('own'),
      if (card.equipment != null) s.equipment(card.equipment),
      if (card.muscles.isNotEmpty) s.musclesOf(card.muscles),
    ].join(' · ');
    final when = marked != null || card.lastAt == null
        ? null
        : shortDateText(s, DateTime.fromMillisecondsSinceEpoch(card.lastAt!.round()));
    return Column(
      children: [
        if (!first)
          Padding(
            padding: const EdgeInsets.only(left: 68),
            child: Container(height: hairline(context), color: t.borderSubtle),
          ),
        Pressable(
          onTap: onTap,
          pressedScale: 1,
          selected: marked,
          haptic: marked == null ? Haptic.none : Haptic.selection,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? Radii.card : 0),
            bottom: Radius.circular(last ? Radii.card : 0),
          ),
          semanticLabel: [card.fullName, about, ?when].join(', '),
          excludeChildSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  EquipmentDisc(card.equipment, selected: marked ?? false),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.fullName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: type.heading.copyWith(fontSize: 16),
                        ),
                        if (about.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            about,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: type.label.copyWith(
                              color: t.fgMuted,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (when != null) ...[
                    const SizedBox(width: Space.x3),
                    Text(
                      when,
                      style: type.label.copyWith(
                        color: t.fgDim,
                        fontFeatures: type.numInline.fontFeatures,
                      ),
                    ),
                  ],
                  if (marked != null) ...[const SizedBox(width: Space.x3), _Mark(on: marked)],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? t.accent : null,
        border: Border.all(color: on ? t.accent : t.border, width: 1.5),
      ),
      child: on ? Icon(Icons.check_rounded, size: 16, color: t.accentInk) : null,
    );
  }
}

class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      SkeletonCard(lines: [0.7, 0.5], leading: true, height: 76),
      SizedBox(height: Space.x2),
      SkeletonCard(lines: [0.5, 0.6], leading: true, height: 76),
      SizedBox(height: Space.x2),
      SkeletonCard(lines: [0.8, 0.4], leading: true, height: 76),
      SizedBox(height: Space.x2),
      SkeletonCard(lines: [0.6, 0.5], leading: true, height: 76),
    ],
  );
}

/// The kinds of equipment with their drawings, two in a row.
class _EquipmentChoice extends StatelessWidget {
  const _EquipmentChoice({required this.chosen});

  final EquipmentKind? chosen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      child: EquipmentGrid(
        chosen: chosen,
        onChanged: (kind) => Navigator.of(context).pop((kind == chosen ? null : kind,)),
        clear: chosen == null ? null : s.fs('allEquipment'),
        onClear: () => Navigator.of(context).pop((null,)),
      ),
    );
  }
}

class EquipmentGrid extends StatelessWidget {
  const EquipmentGrid({
    super.key,
    required this.chosen,
    required this.onChanged,
    this.clear,
    this.onClear,
  });

  final EquipmentKind? chosen;
  final ValueChanged<EquipmentKind> onChanged;
  final String? clear;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < equipmentKinds.length; i += 2) ...[
          if (i > 0) const SizedBox(height: Space.x2),
          Row(
            children: [
              for (final (at, kind) in equipmentKinds.skip(i).take(2).indexed) ...[
                if (at > 0) const SizedBox(width: Space.x2),
                Expanded(
                  child: FittinCard(
                    key: Key('kind-${kind.runtimeType}'),
                    selected: kind == chosen,
                    onTap: () => onChanged(kind),
                    semanticLabel: s.equipment(kind),
                    padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 14),
                    child: Row(
                      children: [
                        EquipmentGlyph(kind, size: 26, color: kind == chosen ? t.accent : t.fgDim),
                        const SizedBox(width: Space.x3),
                        Expanded(
                          child: Text(
                            s.equipment(kind),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.body.copyWith(
                              fontWeight: FontWeight.w500,
                              color: kind == chosen ? t.accent : t.fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        if (clear != null) ...[
          const SizedBox(height: Space.x2),
          TextAction(key: const Key('filter-clear'), label: clear!, onPressed: onClear),
        ],
      ],
    );
  }
}

class _MuscleChoice extends StatelessWidget {
  const _MuscleChoice({required this.chosen});

  final Muscle? chosen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: Space.x2,
              children: [
                for (final muscle in muscles)
                  FittinChip(
                    key: Key('muscle-${muscle.runtimeType}'),
                    label: s.muscle(muscle),
                    selected: muscle == chosen,
                    onTap: () => Navigator.of(context).pop((muscle == chosen ? null : muscle,)),
                  ),
              ],
            ),
          ),
          if (chosen != null)
            TextAction(
              key: const Key('filter-clear'),
              label: s.fs('allMuscles'),
              onPressed: () => Navigator.of(context).pop((null,)),
            ),
        ],
      ),
    );
  }
}
