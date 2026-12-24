/// The classic list (1.6 "traditional", the 2.0 alpha's list): every set of the exercise as
/// a row, and under them, always at the same place under the thumb, the steppers, the RPE
/// and Done of the current one. The same commands and the same speed as the cards.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'rest.dart';
import 'session_screen.dart';
import 'session_sheets.dart';
import 'set_card.dart';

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

  void _done(Found now) {
    if (!widget.state.readyToLog(now)) {
      unawaited(widget.state.askThenLog(now));
      return;
    }
    HapticFeedback.lightImpact();
    unawaited(widget.state.logCurrent());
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
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FittinCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.x1),
                  child: Column(
                    children: [
                      for (final (i, set) in entry.sets.indexed) ...[
                        if (i > 0)
                          Container(
                            height: hairline(context),
                            margin: const EdgeInsets.symmetric(horizontal: Space.x4),
                            color: t.divider,
                          ),
                        KeyedSubtree(
                          key: set.id == now.set.id ? _currentRow : ValueKey(set.id),
                          child: _SetRow(
                            entry: entry,
                            set: set,
                            current: set.id == now.set.id,
                            onTap: () => state.pick(set.id),
                            onMenu: () => showSetMenu(context, state, set.id),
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
        RestWatch(
          workout: view.id,
          builder: (context, rest, over) => GlassSurface(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.setCard)),
            child: SetCardBody(
              key: const Key('set-panel'),
              dock: true,
              state: state,
              view: view,
              found: now,
              rpe: state.rpeOf(now.set),
              rest: rest,
              restOver: over,
              last: rest == null ? null : findSet(view, rest.set) ?? doneBefore(view, now.set.id),
              onDone: () => _done(now),
              onSkip: () {
                HapticFeedback.selectionClick();
                unawaited(state.skipSet());
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// 1 (a warm-up: W1) | aim | done "102.5 × 5 @8" | ✓
class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.entry,
    required this.set,
    required this.current,
    required this.onTap,
    required this.onMenu,
  });

  final EntryView entry;
  final SetView set;
  final bool current;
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
    final aim = shortAim(
      s,
      set,
      bodyweight: equipmentOf(entry, set) == Equipment.bodyweight ? s.ss('bw') : '—',
    );
    return Pressable(
      key: Key('set-row-${set.id}'),
      onTap: onTap,
      onLongPress: onMenu,
      haptic: Haptic.selection,
      pressedScale: 1,
      selected: current,
      semanticLabel:
          '${setLabel(s, entry, set)}, ${done == null ? aim : shortDone(done, timed: isTimed(set))}',
      excludeChildSemantics: true,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        color: current ? t.accentDim : t.accentDim.withValues(alpha: 0),
        constraints: const BoxConstraints(minHeight: Targets.gym),
        padding: const EdgeInsets.symmetric(horizontal: Space.x4),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: FittedBox(
                fit: BoxFit.scaleDown,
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
              flex: 5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    aim,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.numInline.copyWith(
                      color: done != null || skipped ? t.fgMuted : t.fg,
                      decoration: skipped ? TextDecoration.lineThrough : null,
                      decorationColor: t.setSkipped,
                    ),
                  ),
                  if (kind == SetKind.top || kind == SetKind.back)
                    Text(
                      kindWord(s, kind),
                      maxLines: 1,
                      style: type.label.copyWith(fontSize: 12, height: 1.25, color: t.fgMuted),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                done == null
                    ? (skipped ? s.ss('roleSkipped') : '')
                    : shortDone(done, timed: isTimed(set)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: done == null
                    ? type.label.copyWith(color: t.setSkipped)
                    : type.numInline.copyWith(color: t.fg),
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
