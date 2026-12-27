/// The sets of an exercise as a table, and the keys that change its numbers: every number
/// is a cell, a tap on it opens the keys, and Next goes through the cells.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../../../widgets/set_sheets.dart' show showRpePicker;
import '../plan_words.dart';
import '../plans_strings.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'plan_draft.dart';
import 'slot_changes.dart';

/// The widths of the columns: what stands between them is the weight.
const _tag = 22.0, _times = 12.0, _gap = 5.0;

double _setsWidth(BuildContext context) => MediaQuery.sizeOf(context).width < 360 ? 48 : 52;
double _repsWidth(BuildContext context) => MediaQuery.sizeOf(context).width < 360 ? 60 : 78;
double _rpeWidth(BuildContext context) => MediaQuery.sizeOf(context).width < 360 ? 48 : 52;

class SetsTable extends StatelessWidget {
  const SetsTable({
    super.key,
    required this.draft,
    required this.slot,
    required this.groups,
    required this.cursor,
    required this.wrong,
    required this.onCell,
    required this.onDrops,
    required this.onRated,
    required this.onMore,
    required this.onWarmup,
    required this.activeRow,
  });

  final PlanDraft draft;
  final SlotForm slot;
  final List<GroupForm> groups;
  final SetCursor? cursor;

  /// The rows with something to fix.
  final Set<int> wrong;
  final ValueChanged<SetCursor> onCell;

  /// Opens what follows the sets of a row without a rest.
  final ValueChanged<int> onDrops;

  /// Opens how the sets of a row depend on the rating of the top set.
  final ValueChanged<int> onRated;
  final VoidCallback onMore;
  final VoidCallback onWarmup;

  /// On the row of the cursor, to scroll to it.
  final Key activeRow;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    var number = 0;
    Widget head(String text, {double? width, TextAlign align = TextAlign.center}) {
      final label = FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(text));
      return width == null
          ? Expanded(child: Center(child: label))
          : SizedBox(
              width: width,
              child: Center(child: label),
            );
    }

    return FittinCard(
      key: const Key('sets-table'),
      padding: const EdgeInsets.fromLTRB(Space.x2, Space.x3, Space.x2, Space.x1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                const SizedBox(width: _tag),
                head(s.es('sets'), width: _setsWidth(context)),
                const SizedBox(width: _times),
                head(s.es('reps'), width: _repsWidth(context)),
                const SizedBox(width: _gap),
                head(s.es('weight')),
                const SizedBox(width: _gap),
                head('RPE', width: _rpeWidth(context)),
              ],
            ),
          ),
          const SizedBox(height: Space.x2),
          for (final (i, group) in groups.indexed)
            _Row(
              key: cursor?.group == i ? activeRow : null,
              index: i,
              tag: isWork(group) ? '${++number}' : s.es('warmShort'),
              draft: draft,
              slot: slot,
              group: group,
              cursor: cursor?.group == i ? cursor : null,
              wrong: wrong.contains(i),
              onCell: onCell,
              onDrops: () => onDrops(i),
              onRated: () => onRated(i),
            ),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x4),
              child: Text(
                s.es('noSetsYet'),
                textAlign: TextAlign.center,
                style: context.type.body.copyWith(color: t.fgMuted),
              ),
            ),
          // Side by side, or below each other when the words need more room.
          Wrap(
            alignment: WrapAlignment.spaceAround,
            children: [
              TextAction(
                key: const Key('add-sets'),
                icon: Icons.add_rounded,
                label: s.es('addSets'),
                onPressed: onMore,
              ),
              TextAction(
                key: const Key('add-warmup'),
                icon: Icons.add_rounded,
                label: s.es('addWarmup'),
                onPressed: onWarmup,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.index,
    required this.tag,
    required this.draft,
    required this.slot,
    required this.group,
    required this.cursor,
    required this.wrong,
    required this.onCell,
    required this.onDrops,
    required this.onRated,
  });

  final int index;
  final String tag;
  final PlanDraft draft;
  final SlotForm slot;
  final GroupForm group;
  final SetCursor? cursor;
  final bool wrong;
  final ValueChanged<SetCursor> onCell;
  final VoidCallback onDrops;
  final VoidCallback onRated;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final warm = !isWork(group);
    final ink = warm ? t.fgDim : t.fg;
    final number = type.numberAt(18, weight: FontWeight.w500, color: ink);
    final active = cursor;
    String typed(SetField field, String value, {int part = 0}) =>
        active != null && active.field == field && active.part == part && active.typed != null
        ? active.typed!
        : value;

    Widget cell(SetField field, Widget child, String label, {double? width, bool fit = true}) {
      final on = active?.field == field;
      final box = Pressable(
        key: Key('cell-$index-${field.name}'),
        onTap: () => onCell(SetCursor(index, field)),
        haptic: Haptic.selection,
        borderRadius: BorderRadius.circular(Radii.inner),
        selected: on,
        semanticLabel: label,
        excludeChildSemantics: true,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.small),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? t.accentDim : t.fg.withValues(alpha: t.isDark ? 0.055 : 0.045),
            borderRadius: BorderRadius.circular(Radii.inner),
            border: Border.all(color: on ? t.accent : t.accent.withValues(alpha: 0), width: 1.5),
          ),
          child: fit ? FittedBox(fit: BoxFit.scaleDown, child: child) : child,
        ),
      );
      return width == null ? Expanded(child: box) : SizedBox(width: width, child: box);
    }

    final sets = '${group.untilRpe ? '≤' : ''}${typed(SetField.sets, '${group.sets}')}';
    final load = loadParts(s, draft, slot, group);
    final loadNumber = switch (group.load) {
      LoadFormOpen() => load.value,
      LoadFormFixed() => typed(SetField.weight, load.value),
      LoadFormBackOff(:final percent) => '−${typed(SetField.weight, number1(percent))}%',
      LoadFormOfMax(:final percent) ||
      LoadFormOfWorking(:final percent) => '${typed(SetField.weight, number1(percent))}%',
      _ => load.value,
    };
    final rpe = group.rpe;
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: _tag,
            child: Center(
              child: FittedBox(
                child: Text(
                  tag,
                  semanticsLabel: warm ? s.ps('warm') : null,
                  style: type
                      .numberAt(14, weight: FontWeight.w500)
                      .copyWith(color: wrong ? t.warning : t.fgMuted),
                ),
              ),
            ),
          ),
          cell(
            SetField.sets,
            Text(sets, style: number),
            '${s.es('sets')} $sets',
            width: _setsWidth(context),
          ),
          SizedBox(
            width: _times,
            child: ExcludeSemantics(
              child: Text(
                '×',
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: type.label.copyWith(color: t.fgMuted),
              ),
            ),
          ),
          cell(
            SetField.reps,
            _Reps(group.reps, style: number, cursor: active, typed: typed),
            '${s.es('reps')} ${repsForm(s, group.reps)}',
            width: _repsWidth(context),
          ),
          const SizedBox(width: _gap),
          cell(
            SetField.weight,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(loadNumber, style: number.copyWith(height: 1.2)),
                  ),
                ),
                if (load.of case final of?)
                  _WholeWord(
                    of,
                    short: load.short,
                    style: type.label.copyWith(
                      fontSize: 12,
                      height: 1.2,
                      color: t.fgMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
              ],
            ),
            '${s.es('weight')} ${loadLine(s, draft, slot, group)}',
            fit: false,
          ),
          const SizedBox(width: _gap),
          cell(
            SetField.rpe,
            Text(
              rpe == null ? '–' : rpeText(rpe),
              style: rpe == null ? number.copyWith(color: t.fgFaint) : number,
            ),
            rpe == null ? s.es('noRpe') : 'RPE ${rpeText(rpe)}',
            width: _rpeWidth(context),
          ),
        ],
      ),
    );
    final drops = dropsText(s, group.drops);
    final rated = group.rated;
    if (drops == null && rated == null) return row;
    Widget under(String key, IconData icon, String text, VoidCallback onTap) => Pressable(
      key: Key('$key-$index'),
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.min),
        padding: const EdgeInsets.only(left: _tag + Space.x2, right: Space.x2, bottom: 6),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(icon, size: 16, color: t.fgMuted),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Text(text, style: type.label.copyWith(color: t.fgDim)),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        if (rated != null) under('rated', Icons.speed_rounded, ratedRule(s, rated), onRated),
        if (drops != null) under('drops', Icons.south_east_rounded, drops, onDrops),
      ],
    );
  }
}

/// [text], or [short] where the whole of it does not fit. It is not made smaller.
class _WholeWord extends StatelessWidget {
  const _WholeWord(this.text, {required this.short, required this.style});

  final String text;
  final String? short;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final fits = painter.width <= box.maxWidth;
      painter.dispose();
      return Text(fits ? text : short ?? text, maxLines: 1, softWrap: false, style: style);
    },
  );
}

/// "5", "8–12", "5+", "30 s", with the number that is typed into in the accent.
class _Reps extends StatelessWidget {
  const _Reps(this.reps, {required this.style, required this.cursor, required this.typed});

  final Reps reps;
  final TextStyle style;
  final SetCursor? cursor;
  final String Function(SetField field, String value, {int part}) typed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = cursor?.field == SetField.reps && hasUpper(reps);
    TextSpan part(int at, int value) => TextSpan(
      text: typed(SetField.reps, '$value', part: at),
      style: on && cursor!.part == at ? TextStyle(color: t.accent) : null,
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: switch (reps) {
          RepsRange(:final min, :final max) => [
            part(0, min),
            const TextSpan(text: '–'),
            part(1, max),
          ],
          RepsAmrap(:final min, :final cap?) => [
            part(0, min),
            const TextSpan(text: '–'),
            part(1, cap),
            const TextSpan(text: '+'),
          ],
          RepsAmrap(:final min) => [part(0, min), const TextSpan(text: '+')],
          RepsSeconds(:final seconds) => [
            part(0, seconds),
            TextSpan(text: ' s', style: context.type.unitFor(style)),
          ],
          RepsFixed(:final reps) => [part(0, reps)],
          _ => const [TextSpan(text: '?')],
        },
      ),
    );
  }
}

/// The keys for the cell that is typed into, and the kinds of value it can have.
class SetKeys extends StatelessWidget {
  const SetKeys({
    super.key,
    required this.draft,
    required this.slot,
    required this.groups,
    required this.cursor,
    required this.unit,
    required this.onGroup,
    required this.onCursor,
    required this.onOptions,
  });

  final PlanDraft draft;
  final SlotForm slot;
  final List<GroupForm> groups;
  final SetCursor cursor;
  final WeightUnit unit;
  final ValueChanged<GroupForm> onGroup;

  /// Null hides the keys.
  final ValueChanged<SetCursor?> onCursor;
  final VoidCallback onOptions;

  GroupForm get _group => groups[cursor.group];

  void _key(String key) {
    final decimal = cursor.field == SetField.weight;
    if (key == '.' && !decimal) return;
    final digits = switch (cursor.field) {
      SetField.sets => 2,
      SetField.reps => _group.reps is RepsSeconds ? 4 : 3,
      _ => _group.load is LoadFormFixed ? 4 : 3,
    };
    final text = NumberKeys.type(
      cursor.typed ?? _now(),
      key,
      fresh: cursor.typed == null,
      maxDigits: digits,
    );
    onCursor(cursor.withTyped(text));
    onGroup(withTyped(_group, cursor, text));
  }

  /// What the cell holds, as it would be typed.
  String _now() => switch (cursor.field) {
    SetField.sets => '${_group.sets}',
    SetField.reps => switch (_group.reps) {
      RepsFixed(:final reps) => '$reps',
      RepsRange(:final min, :final max) => '${cursor.part == 0 ? min : max}',
      RepsAmrap(:final min, :final cap) => '${cursor.part == 0 ? min : cap}',
      RepsSeconds(:final seconds) => '$seconds',
      _ => '',
    },
    _ => switch (_group.load) {
      LoadFormFixed(:final weight) => number(weight.value),
      LoadFormOfMax(:final percent) ||
      LoadFormBackOff(:final percent) ||
      LoadFormOfWorking(:final percent) => number1(percent),
      _ => '',
    },
  };

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final next = nextCell(groups, cursor);
    final chips = _chips(context, s);
    final open = cursor.field == SetField.weight && _group.load is LoadFormOpen;
    return Container(
      key: const Key('set-keys'),
      decoration: BoxDecoration(
        color: t.surfaceSolid,
        border: Border(
          top: BorderSide(color: t.cardHairline, width: hairline(context)),
        ),
      ),
      padding: EdgeInsets.fromLTRB(side, Space.x1, side, Space.x3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: Targets.min,
                  child: ShaderMask(
                    // The last chip runs out under the buttons.
                    shaderCallback: (box) => LinearGradient(
                      stops: const [0.9, 1],
                      colors: [t.fg, t.fg.withValues(alpha: 0)],
                    ).createShader(box),
                    blendMode: BlendMode.dstIn,
                    child: ListView(
                      key: Key('kinds-${cursor.field.name}'),
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(right: Space.x6),
                      children: [
                        for (final chip in chips)
                          Padding(padding: const EdgeInsets.only(right: 6), child: chip),
                      ],
                    ),
                  ),
                ),
              ),
              _IconKey(
                key: const Key('row-options'),
                icon: Icons.more_horiz_rounded,
                label: s.es('rowOptions'),
                onTap: onOptions,
              ),
              _IconKey(
                key: const Key('keys-hide'),
                icon: Icons.keyboard_arrow_down_rounded,
                label: s.es('hideKeys'),
                onTap: () => onCursor(null),
              ),
            ],
          ),
          if (cursor.field == SetField.rpe)
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: RpeRuler(
                key: const Key('editor-rpe'),
                value: _group.rpe,
                onChanged: (rpe) => onGroup(
                  _group.copyWith(rpe: () => rpe, untilRpe: rpe != null && _group.untilRpe),
                ),
                onMore: () async {
                  final chosen = await showRpePicker(context, value: _group.rpe);
                  if (chosen != null) onGroup(_group.copyWith(rpe: () => chosen.value));
                },
              ),
            )
          else if (open)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x3),
              child: Text(
                s.es(_group.rpe == null ? 'openHelp' : 'openRpeHelp'),
                style: type.body.copyWith(color: t.fgDim),
              ),
            )
          else
            NumberKeys(
              onKey: _key,
              action: s.es(next == null ? 'done' : 'next'),
              actionIcon: next == null ? Icons.check_rounded : Icons.arrow_forward_rounded,
              actionKey: const Key('keys-next'),
              onAction: () => onCursor(next),
            ),
        ],
      ),
    );
  }

  List<Widget> _chips(BuildContext context, Strings s) {
    Widget chip(String key, String label, bool selected, VoidCallback onTap) =>
        FittinChip(key: Key('kind-$key'), label: label, selected: selected, onTap: onTap);
    switch (cursor.field) {
      case SetField.sets:
        return [
          chip('exact', s.es('setsExact'), !_group.untilRpe, () {
            onGroup(_group.copyWith(untilRpe: false));
          }),
          chip('until', s.es('setsUntil'), _group.untilRpe, () {
            onGroup(_group.copyWith(untilRpe: true, rpe: () => _group.rpe ?? 9));
          }),
        ];
      case SetField.reps:
        final now = repsKind(_group.reps);
        void to(Reps reps) {
          onCursor(SetCursor(cursor.group, SetField.reps));
          onGroup(_group.copyWith(reps: reps));
        }
        final reps = _group.reps;
        return [
          for (final (kind, key) in const [
            (RepsKind.exact, 'repsExact'),
            (RepsKind.range, 'repsRange'),
            (RepsKind.atLeast, 'repsAtLeast'),
            (RepsKind.seconds, 'repsSeconds'),
          ])
            chip(kind.name, s.es(key), now == kind, () => to(repsAs(reps, kind))),
          if (reps is RepsAmrap)
            chip('cap', s.es('repsCap'), reps.cap != null, () {
              to(RepsAmrap(min: reps.min, cap: reps.cap == null ? reps.min + 5 : null));
            }),
        ];
      case SetField.weight:
        final now = loadKind(_group.load);
        final kg = isKg(unit);
        return [
          for (final (kind, label) in [
            (LoadKind.ofMax, s.es('ofMaxChip', {'max': maxOf(s, draft, slot)})),
            kg ? (LoadKind.kg, 'kg') : (LoadKind.lb, 'lb'),
            (LoadKind.backOff, s.es('backOffChip')),
            (LoadKind.working, s.es('ofWorking')),
            (LoadKind.open, s.es('yourChoice')),
            kg ? (LoadKind.lb, 'lb') : (LoadKind.kg, 'kg'),
          ])
            chip(kind.name, label, now == kind, () {
              onCursor(SetCursor(cursor.group, SetField.weight));
              onGroup(_group.copyWith(load: loadAs(_group.load, kind)));
            }),
        ];
      case SetField.rpe:
        return [
          chip('none', s.es('noRpe'), _group.rpe == null, () {
            onGroup(_group.copyWith(rpe: () => null, untilRpe: false));
          }),
        ];
    }
  }
}

class _IconKey extends StatelessWidget {
  const _IconKey({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    haptic: Haptic.selection,
    overlay: false,
    pressedScale: 0.92,
    tooltip: label,
    semanticLabel: label,
    excludeChildSemantics: true,
    child: SizedBox.square(
      dimension: Targets.min,
      child: Icon(icon, size: 24, color: context.tokens.fgDim),
    ),
  );
}
