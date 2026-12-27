/// The classic list (1.6 "traditional", the 2.0 alpha's list): every set of the exercise as
/// a row, and under them, always at the same place under the thumb, a low card with the
/// numbers, the steppers and the RPE of the current one. The same dock, commands and speed
/// as the cards.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'rest.dart';
import 'session_screen.dart';
import 'set_card.dart';
import 'set_sheet.dart';

class ClassicList extends StatefulWidget {
  const ClassicList({
    super.key,
    required this.state,
    required this.view,
    required this.entry,
    required this.current,
  });

  final SessionState state;
  final WorkoutView view;
  final EntryView entry;
  final Found? current;

  @override
  State<ClassicList> createState() => _ClassicListState();
}

class _ClassicListState extends State<ClassicList> {
  final _currentRow = GlobalKey();

  @override
  void didUpdateWidget(ClassicList old) {
    super.didUpdateWidget(old);
    if (old.current?.set.id == widget.current?.set.id) return;
    // The current row stays in sight above the dock.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentRow.currentContext;
      if (row == null || !row.mounted) return;
      Scrollable.ensureVisible(
        row,
        alignment: 0.5,
        duration: Motion.of(row, Motion.small),
        curve: Motion.enter,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final state = widget.state, view = widget.view, entry = widget.entry;
    final now = widget.current;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    if (now == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(side, Space.x2, side, 0),
        child: NoSetCard(state: state, view: view),
      );
    }
    return Column(
      children: [
        Expanded(
          child: _FadeOut(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FittinCard(
                    padding: const EdgeInsets.all(Space.x1),
                    child: Column(
                      children: [
                        for (final (i, set) in entry.sets.indexed) ...[
                          if (i > 0)
                            Container(
                              height: hairline(context),
                              margin: const EdgeInsets.symmetric(horizontal: Space.x3),
                              // The tint of the current row has edges of its own.
                              color: set.id == now.set.id || entry.sets[i - 1].id == now.set.id
                                  ? t.divider.withValues(alpha: 0)
                                  : t.divider,
                            ),
                          KeyedSubtree(
                            key: set.id == now.set.id ? _currentRow : ValueKey(set.id),
                            child: _SetRow(
                              entry: entry,
                              set: set,
                              current: set.id == now.set.id,
                              hideRpe: state.hidesTarget(set),
                              onTap: () => state.pick(set.id),
                              onMenu: () {
                                state.pick(set.id);
                                showSetSheet(context, state);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.x1),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextAction(
                      icon: Icons.add_rounded,
                      label: s.t('addSet'),
                      onPressed: () => state.addSet(entry.id),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: RestWatch(
            workout: view.id,
            builder: (context, rest, phase) => SetFrame(
              rest: rest,
              child: SetCardBody(
                key: const Key('set-panel'),
                panel: true,
                state: state,
                view: view,
                found: now,
                rest: rest,
                phase: phase,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The list ends softly above the card, which floats over it.
class _FadeOut extends StatelessWidget {
  const _FadeOut({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (box) => LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: const [Colors.transparent, Colors.black],
      stops: [0, (Space.x5 / box.height).clamp(0.0, 1.0)],
    ).createShader(box),
    child: child,
  );
}

/// "1" (a warm-up: "W1"), the numbers of the set, RPE and tick once it is done. What the
/// plan had stands small under numbers that differ from it.
class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.entry,
    required this.set,
    required this.current,
    required this.hideRpe,
    required this.onTap,
    required this.onMenu,
  });

  final EntryView entry;
  final SetView set;
  final bool current;

  /// As in [planShort].
  final bool hideRpe;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final done = set.done;
    final skipped = isSkipped(set);
    final kind = kindOf(entry, set);
    final at = placeOf(entry, set).$1;
    final body = equipmentOf(entry, set) == Equipment.bodyweight ? s.ss('bw') : '—';
    final String numbers;
    if (done == null) {
      numbers = shortAim(s, set, bodyweight: body);
    } else if (isTimed(set)) {
      numbers = shortDone(done, timed: true).split(' @').first;
    } else {
      numbers = '${done.weight == null ? body : number(done.weight!.value)} × ${done.reps}';
    }
    final small = [
      if (kind == SetKind.top || kind == SetKind.back) kindWord(s, kind),
      if (done != null && set.planned != null && differsFromPlan(set, done.weight, done.reps))
        '${s.ss('prescribed')} ${planShort(s, set, hideRpe: hideRpe)}',
    ].join(' · ');
    return Pressable(
      key: Key('set-row-${set.id}'),
      onTap: onTap,
      onLongPress: onMenu,
      haptic: Haptic.selection,
      pressedScale: 1,
      selected: current,
      semanticLabel: [
        setLabel(s, entry, set),
        numbers,
        if (done != null) s.ss('roleDone'),
        if (skipped) s.ss('roleSkipped'),
        if (done?.rpe != null) s.ss('rpePill', {'v': number(done!.rpe!)}),
        if (small.isNotEmpty) small,
      ].join(', '),
      excludeChildSemantics: true,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        decoration: BoxDecoration(
          color: current ? t.accentDim : t.accentDim.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(Radii.card - Space.x1),
        ),
        constraints: const BoxConstraints(minHeight: Targets.gym),
        padding: const EdgeInsets.symmetric(horizontal: Space.x3),
        child: Row(
          children: [
            SizedBox(
              width: 38,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  kind == SetKind.warm ? s.ss('warmShort', {'i': at}) : '$at',
                  style: type.numInline.copyWith(
                    fontSize: 14,
                    color: current ? t.accent : t.fgMuted,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    numbers,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.numInline.copyWith(
                      color: skipped ? t.fgMuted : t.fg,
                      decoration: skipped ? TextDecoration.lineThrough : null,
                      decorationColor: t.setSkipped,
                    ),
                  ),
                  if (small.isNotEmpty)
                    Text(
                      small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.label.copyWith(fontSize: 12, height: 1.25, color: t.fgMuted),
                    ),
                ],
              ),
            ),
            if (skipped)
              Text(s.ss('roleSkipped'), style: type.label.copyWith(color: t.setSkipped))
            else if (done?.rpe != null)
              Text(
                s.ss('rpePill', {'v': number(done!.rpe!)}),
                style: type.label.copyWith(
                  color: t.fgDim,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            const SizedBox(width: Space.x3),
            SizedBox(
              width: 22,
              child: done == null
                  ? null
                  : Icon(
                      missed(set) ? Icons.remove_rounded : Icons.check_rounded,
                      size: 20,
                      color: missed(set) ? t.danger : t.success,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
