/// The parts of the session screen: the list of exercises, the panel of the current set
/// pinned at the bottom with the rest timer, and the menus.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../design/design.dart' hide RpeChips;
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'session_logic.dart';
import 'session_screen.dart';

const rpeValues = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];

/// "12:34" since the workout started; the date when it started more than 12 hours ago.
class Elapsed extends StatefulWidget {
  const Elapsed({super.key, required this.startedAt});

  final double startedAt;

  @override
  State<Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<Elapsed> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final ms = DateTime.now().millisecondsSinceEpoch - widget.startedAt;
    if (ms > 12 * 3600e3) return Text(s.t('startedOn', {'date': dateText(s, widget.startedAt)}));
    return Text(clock((ms / 1000).floor()));
  }
}

// ---- The list ----

class SessionList extends StatelessWidget {
  const SessionList({super.key, required this.state, required this.view, required this.current});

  final SessionState state;
  final WorkoutView view;
  final Found? current;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final open = state.openEntry ?? current?.entry.id;
    final groups = <List<EntryView>>[];
    for (final entry in view.entries) {
      final last = groups.lastOrNull;
      if (entry.superset != null && last != null && last.first.superset == entry.superset) {
        last.add(entry);
      } else {
        groups.add([entry]);
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
      children: [
        if (view.entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Muted(s.t('noSets'))),
          ),
        for (final group in groups)
          if (group.length > 1)
            _Superset(state: state, view: view, entries: group, open: open, current: current)
          else if (group.first.id == open)
            ExerciseCard(state: state, view: view, entry: group.first, current: current)
          else
            _ClosedCard(state: state, view: view, entry: group.first),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: state.addExercise,
          icon: const Icon(Icons.add_rounded),
          label: Text(s.t('addExercise')),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        if (view.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _NoteLine(text: view.note),
          ),
      ],
    );
  }
}

String _progress(EntryView entry) =>
    '${entry.sets.where((set) => set.done != null).length}/${entry.sets.length}';

bool _allDone(EntryView entry) =>
    entry.sets.isNotEmpty && entry.sets.every((set) => set.done != null);

/// A label like "A1" for an exercise of a superset.
String? _groupLabel(WorkoutView view, EntryView entry) {
  final label = entry.superset;
  if (label == null || entry.skipped) return null;
  final group = members(view, entry);
  if (group.length < 2) return null;
  return '$label${group.indexWhere((other) => other.id == entry.id) + 1}';
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: p.surfaceSelected, borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class _Superset extends StatelessWidget {
  const _Superset({
    required this.state,
    required this.view,
    required this.entries,
    required this.open,
    required this.current,
  });

  final SessionState state;
  final WorkoutView view;
  final List<EntryView> entries;
  final String? open;
  final Found? current;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final isOpen = entries.any((entry) => entry.id == open);
    return Panel(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
      onTap: isOpen ? null : () => state.openCard(entries.first),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.swap_vert_rounded, size: 16, color: p.fgDim),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.t('supersetAlt', {'g': entries.first.superset}),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.fgDim),
                ),
              ),
            ],
          ),
          for (final entry in entries)
            if (isOpen)
              ExerciseCard(state: state, view: view, entry: entry, current: current, inGroup: true)
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    _GroupLabel(_groupLabel(view, entry) ?? '–'),
                    Expanded(
                      child: Text(
                        entry.exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Muted(_progress(entry), size: 14),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ClosedCard extends StatelessWidget {
  const _ClosedCard({required this.state, required this.view, required this.entry});

  final SessionState state;
  final WorkoutView view;
  final EntryView entry;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final next = firstOpen(entry);
    return Panel(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      onTap: () => state.openCard(entry),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 42),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: entry.skipped ? p.fgDim : p.fg,
                    ),
                  ),
                  if (next != null) Muted(aimText(s, next), size: 13, maxLines: 1),
                ],
              ),
            ),
            Muted(_progress(entry), size: 14),
            const SizedBox(width: 6),
            if (entry.skipped)
              Tag(s.t('skippedTag'))
            else if (_allDone(entry))
              const Tag('', icon: Icons.check_rounded, accent: true),
            Icon(Icons.expand_more_rounded, color: p.fgMuted),
          ],
        ),
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.sticky_note_2_outlined, size: 17, color: p.fgDim),
          const SizedBox(width: 6),
          Expanded(child: Muted(text)),
        ],
      ),
    );
  }
}

class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.state,
    required this.view,
    required this.entry,
    required this.current,
    this.inGroup = false,
  });

  final SessionState state;
  final WorkoutView view;
  final EntryView entry;
  final Found? current;
  final bool inGroup;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final label = _groupLabel(view, entry);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (label != null) _GroupLabel(label),
            Expanded(
              child: Text(
                entry.exercise.name,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: entry.skipped ? p.fgDim : p.fg,
                ),
              ),
            ),
            if (entry.skipped)
              Tag(s.t('skippedTag'))
            else if (_allDone(entry))
              const Tag('', icon: Icons.check_rounded, accent: true),
            IconButton(
              tooltip: s.t('exOptions', {'name': entry.exercise.name}),
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => showExerciseMenu(context, state, entry.id),
            ),
          ],
        ),
        if (entry.swappedFrom != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              s.t('swappedFrom', {'name': entry.swappedFrom!.name}),
              style: const TextStyle(fontSize: 13.5),
            ),
          ),
        if (entry.skipped)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(s.t('skippedInfo'), style: const TextStyle(fontSize: 13.5)),
          ),
        if (entry.hint.isNotEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Muted(entry.hint)),
        if (entry.lastTime.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Muted('${s.t('lastTime')}: ${lastTimeText(s, entry.lastTime)}'),
          ),
        if (entry.note.isNotEmpty) _NoteLine(text: entry.note),
        for (final set in entry.sets)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SetRow(
              key: current?.set.id == set.id ? state.currentKey : null,
              state: state,
              entry: entry,
              set: set,
              isCurrent: current?.set.id == set.id,
            ),
          ),
        if (!entry.skipped)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: OutlinedButton.icon(
                onPressed: () => state.addSet(entry.id),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: Text(s.t('addSet')),
                style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
              ),
            ),
          ),
      ],
    );
    if (inGroup) {
      return Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.borderSubtle)),
        ),
        child: content,
      );
    }
    return Panel(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 4, 10, 10),
      child: content,
    );
  }
}

class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.state,
    required this.entry,
    required this.set,
    required this.isCurrent,
  });

  final SessionState state;
  final EntryView entry;
  final SetView set;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final done = set.done;
    final leftOut = done == null && entry.skipped;
    final suggested = targetWeight(set.planned?.target);
    final lines = <String>[];
    final String main;
    if (done != null) {
      main = doneText(s, done, timed: isTimed(set));
      final aimWeight = set.aimWeight;
      final differs =
          (done.weight != null && aimWeight != null && !sameWeight(done.weight!, aimWeight)) ||
          (set.aimReps != null && done.reps != set.aimReps) ||
          missed(set);
      if (differs) lines.add(s.t('aimWas', {'aim': aimText(s, set)}));
    } else {
      main = aimText(s, set);
      final aim = set.aimWeight;
      if (suggested != null && (aim == null || !sameWeight(aim, suggested))) {
        lines.add(s.t('sugWas', {'w': weightText(suggested)}));
      }
      final reps = set.planned?.reps;
      if (reps is RepsAmrap) lines.add(s.t('amrapShort', {'min': reps.min}));
    }
    final Widget status;
    if (done != null) {
      status = missed(set)
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.fgMuted, width: 1.5),
              ),
              child: Text(
                s.t('repsOf', {'n': done.reps, 'of': minReps(set.planned?.reps)}),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            )
          : Icon(Icons.check_rounded, color: p.accent, size: 24, semanticLabel: s.t('doneTag'));
    } else if (leftOut) {
      status = Muted(s.t('leftOut'), size: 13);
    } else if (isCurrent) {
      status = Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(999)),
        child: Text(
          s.t('now'),
          style: TextStyle(color: p.accentInk, fontWeight: FontWeight.w700, fontSize: 13),
        ),
      );
    } else {
      status = const SizedBox.shrink();
    }
    final flash = state.justDone == set.id;
    return Opacity(
      opacity: leftOut ? 0.55 : 1,
      child: Material(
        color: isCurrent ? p.accentDim : p.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: isCurrent ? p.accent : Colors.transparent, width: 1.5),
        ),
        child: InkWell(
          key: Key('set-row-${set.id}'),
          borderRadius: BorderRadius.circular(12),
          onTap: leftOut ? null : () => state.pick(set.id),
          child: TweenAnimationBuilder<double>(
            key: ValueKey('${set.id}-${flash && done != null}'),
            tween: Tween(begin: flash && done != null ? 1 : 0, end: 0),
            duration: const Duration(milliseconds: 600),
            builder: (context, glow, child) => DecoratedBox(
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: glow * 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: child,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 68,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            kindWord(s, kindOf(entry, set)),
                            style: TextStyle(
                              fontSize: 13,
                              color: p.fgDim,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (set.planned?.optional ?? false)
                            Text(
                              s.t('optional'),
                              style: TextStyle(fontSize: 11.5, color: p.fgMuted),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            main,
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.25,
                              fontWeight: done != null ? FontWeight.w800 : FontWeight.w600,
                              fontFeatures: tabular,
                            ),
                          ),
                          for (final line in lines) Muted(line, size: 12.5),
                          if (set.note.isNotEmpty) Muted('✎ ${set.note}', size: 12.5, maxLines: 1),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    status,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---- The dock: rest and the current set ----

class Dock extends StatelessWidget {
  const Dock({super.key, required this.state, required this.view, required this.current});

  final SessionState state;
  final WorkoutView view;
  final Found? current;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final p = context.tokens;
    final rest = app.rest;
    final now = current;
    final open = openCount(view);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.borderSubtle)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        boxShadow: [BoxShadow(color: p.shadowStrong, blurRadius: 24, offset: const Offset(0, -6))],
      ),
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rest != null && rest.workout == view.id) RestBar(rest: rest),
              if (now != null)
                SetPanel(state: state, view: view, found: now)
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                  child: Text(
                    view.entries.isEmpty
                        ? s.t('noSets')
                        : open > 0
                        ? s.n('noOpenSets', open)
                        : s.t('allDone'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: p.fgDim),
                  ),
                ),
                if (view.entries.isEmpty)
                  BigButton(
                    label: s.t('addExercise'),
                    icon: Icons.add_rounded,
                    onPressed: state.addExercise,
                  )
                else
                  BigButton(
                    key: const Key('finish-workout'),
                    label: s.t('finishWorkout'),
                    icon: Icons.check_rounded,
                    onPressed: state.finish,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RestBar extends StatefulWidget {
  const RestBar({super.key, required this.rest});

  final RestTimer rest;

  @override
  State<RestBar> createState() => _RestBarState();
}

/// Shows the rest; the app beeps at its end (AppState), on any screen.
class _RestBarState extends State<RestBar> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final p = context.tokens;
    final left = (widget.rest.end - DateTime.now().millisecondsSinceEpoch) / 1000;
    final over = left <= 0;
    final share = widget.rest.seconds <= 0 ? 0.0 : (left / widget.rest.seconds).clamp(0.0, 1.0);
    final ink = over ? p.accentInk : p.fg;
    final compact = MediaQuery.sizeOf(context).height < 700;
    return Container(
      key: const Key('rest'),
      margin: const EdgeInsets.only(bottom: 8),
      constraints: BoxConstraints(minHeight: compact ? 48 : 52),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: over ? p.accent : p.surfaceHi,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          if (!over)
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: share,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.accentDim,
                    border: Border(right: BorderSide(color: p.accent, width: 2)),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
            child: Row(
              children: [
                Icon(Icons.timer_outlined, size: 18, color: over ? p.accentInk : p.fgDim),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    s.t(over ? 'restOver' : 'rest'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: over ? p.accentInk : p.fgDim,
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: false,
                    child: Text(
                      over ? '+${clock((-left).floor())}' : clock(left.ceil()),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: ink,
                        fontFeatures: tabular,
                      ),
                    ),
                  ),
                ),
                _RestButton(label: s.t('plus30'), over: over, onTap: () => app.addRest(30)),
                const SizedBox(width: 4),
                _RestButton(label: s.t(over ? 'close' : 'skip'), over: over, onTap: app.stopRest),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestButton extends StatelessWidget {
  const _RestButton({required this.label, required this.over, required this.onTap});

  final String label;
  final bool over;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    return Material(
      // On the accent bar once the rest is over: a shade of the ink on it.
      color: over ? p.accentInk.withValues(alpha: 0.1) : p.surfaceSelected,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: over ? p.accentInk : p.fg,
            ),
          ),
        ),
      ),
    );
  }
}

class SetPanel extends StatelessWidget {
  const SetPanel({super.key, required this.state, required this.view, required this.found});

  final SessionState state;
  final WorkoutView view;
  final Found found;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final entry = found.entry;
    final set = found.set;
    final done = set.done;
    final timed = isTimed(set);
    final compact = MediaQuery.sizeOf(context).height < 700;
    final target = set.planned?.target;
    final label = _groupLabel(view, entry);
    final weight = done != null ? done.weight : set.aimWeight;
    final showWeight = !timed || weight != null || target is TargetLoad;
    final reps = done?.reps ?? set.aimReps;
    final rpe = done != null ? done.rpe : state.rpe[set.id];
    final hasWhy = target is TargetLoad || weight != null;

    String weightSub;
    if (weight != null) {
      final plates = set.plates;
      final sameAsAim = set.aimWeight != null && sameWeight(set.aimWeight!, weight);
      weightSub = plates != null && sameAsAim
          ? platesText(s, plates)
          : target is TargetLoad || target is TargetMissing
          ? ''
          : s.t('yourChoice');
    } else {
      final last = lastWeight(entry, set);
      weightSub = last != null
          ? s.t('lastW', {'w': weightText(last)})
          : needsWeight(entry, set)
          ? s.t('yourChoice')
          : s.t('noWeightBw');
    }
    final plannedReps = set.planned?.reps;
    final String repsSub;
    if (timed) {
      repsSub = plannedReps is RepsSeconds && reps != plannedReps.seconds
          ? s.t('aimSecs', {'n': plannedReps.seconds})
          : s.t('secs');
    } else if (plannedReps is RepsAmrap) {
      repsSub = s.t('amrapShort', {'min': plannedReps.min});
    } else if (plannedReps is RepsRange) {
      repsSub = s.t('aimReps', {'n': repsText(plannedReps)});
    } else if (plannedReps is RepsFixed && reps != null && reps != plannedReps.reps) {
      repsSub = s.t('aimReps', {'n': plannedReps.reps});
    } else {
      repsSub = s.t('reps');
    }
    final offer = state.offer;
    final showOffer = offer != null && offer.set == set.id && done == null;

    return Column(
      key: const Key('set-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 44 : 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (label != null) _GroupLabel(label),
                        Expanded(
                          child: Text(
                            entry.exercise.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    if (done != null)
                      Row(
                        children: [
                          Icon(Icons.check_rounded, size: 16, color: p.accent),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              s.t('doneEdit'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.accent,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Muted(
                        '${setLabel(s, entry, set)} · ${s.t('aimIs', {'aim': aimText(s, set)})}',
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
              if (hasWhy)
                IconButton(
                  tooltip: s.t('whyWeight'),
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: () => state.showWhyOf(set.id),
                ),
              IconButton(
                tooltip: s.t('setOptions'),
                icon: const Icon(Icons.more_horiz_rounded),
                onPressed: () => showSetMenu(context, state, set.id),
              ),
            ],
          ),
        ),
        if (showWeight)
          ValueRow(
            key: const Key('weight-row'),
            compact: compact,
            value: weight == null ? null : number(weight.value),
            unit: unitText(weight?.unit ?? context.app.unit),
            sub: weightSub,
            less: s.t('lessWeight'),
            more: s.t('moreWeight'),
            type: s.t('typeWeight'),
            onLess: weight == null
                ? () => state.typeWeight(set.id)
                : () => state.stepWeight(set.id, const PickLighter()),
            onMore: weight == null
                ? () => state.typeWeight(set.id)
                : () => state.stepWeight(set.id, const PickHeavier()),
            onType: () => state.typeWeight(set.id),
          ),
        ValueRow(
          key: const Key('reps-row'),
          compact: compact,
          value: reps?.toString(),
          unit: timed ? 's' : '',
          sub: repsSub,
          need: reps == null && plannedReps is RepsAmrap,
          less: s.t(timed ? 'lessTime' : 'fewerReps'),
          more: s.t(timed ? 'moreTime' : 'moreReps'),
          type: s.t(timed ? 'typeTime' : 'typeReps'),
          onLess: () => state.stepReps(set.id, -1),
          onMore: () => state.stepReps(set.id, 1),
          onType: () => state.typeReps(set.id),
        ),
        if (showOffer)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            decoration: BoxDecoration(
              color: p.accentDim,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.accent.withValues(alpha: 0.55)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.n('offer', offer.ids.length),
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.accent,
                          side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.5),
                        ),
                        onPressed: () => state.answerOffer(true),
                        child: Text(s.t('changeThem'), textAlign: TextAlign.center),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => state.answerOffer(false),
                        child: Text(s.t('onlyThis'), textAlign: TextAlign.center),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          RpeChips(compact: compact, value: rpe, onTap: (value) => state.chooseRpe(set.id, value)),
        SizedBox(height: compact ? 8 : 10),
        if (done != null)
          BigButton(
            key: const Key('next-set'),
            label: s.t('nextSet'),
            icon: Icons.chevron_right_rounded,
            quiet: true,
            height: compact ? 54 : 60,
            onPressed: state.doneTapped,
          )
        else
          BigButton(
            key: const Key('done'),
            label: s.t('done'),
            icon: Icons.check_rounded,
            height: compact ? 54 : 60,
            onPressed: state.doneTapped,
          ),
      ],
    );
  }
}

class ValueRow extends StatelessWidget {
  const ValueRow({
    super.key,
    required this.compact,
    required this.value,
    required this.unit,
    required this.sub,
    required this.less,
    required this.more,
    required this.type,
    required this.onLess,
    required this.onMore,
    required this.onType,
    this.need = false,
  });

  final bool compact;
  final String? value;
  final String unit;
  final String sub;
  final String less, more, type;
  final VoidCallback onLess, onMore, onType;
  final bool need;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    final height = compact ? 56.0 : 64.0;
    Widget stepper(IconData icon, String label, VoidCallback onTap) => SizedBox(
      width: 60,
      height: height,
      child: Material(
        color: p.surfaceHi,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Icon(icon, size: 28, color: p.fg, semanticLabel: label),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: compact ? 4 : 6),
      child: Row(
        children: [
          stepper(Icons.remove_rounded, less, onLess),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              label: type,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onType,
                child: Container(
                  constraints: BoxConstraints(minHeight: height),
                  decoration: need
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.accent.withValues(alpha: 0.55), width: 2),
                        )
                      : null,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: value ?? '–',
                                style: TextStyle(
                                  fontSize: compact ? 36 : 44,
                                  height: 1.02,
                                  fontWeight: FontWeight.w800,
                                  color: value == null ? p.fgMuted : p.fg,
                                  fontFeatures: tabular,
                                ),
                              ),
                              if (unit.isNotEmpty)
                                TextSpan(
                                  text: ' $unit',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: p.fgDim,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (sub.isNotEmpty)
                        Text(
                          sub,
                          maxLines: need ? 2 : 1,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: need ? p.accent : p.fgDim,
                            fontWeight: need ? FontWeight.w600 : FontWeight.w400,
                            fontFeatures: tabular,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          stepper(Icons.add_rounded, more, onMore),
        ],
      ),
    );
  }
}

class RpeChips extends StatelessWidget {
  const RpeChips({super.key, required this.compact, required this.value, required this.onTap});

  final bool compact;
  final double? value;
  final ValueChanged<double> onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final label = Padding(
      padding: const EdgeInsets.only(right: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'RPE',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.fgDim),
            ),
            Text(s.t('optional'), style: TextStyle(fontSize: 11, color: p.fgMuted)),
          ],
        ),
      ),
    );
    final chips = [
      for (final rpe in rpeValues)
        SmallChip(label: number(rpe), on: value == rpe, onTap: () => onTap(rpe)),
    ];
    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              label,
              for (final chip in chips)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: SizedBox(width: 52, child: chip),
                ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GridView.count(
        crossAxisCount: 5,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1.45,
        children: [label, ...chips],
      ),
    );
  }
}

// ---- Menus and sheets ----

void showWorkoutMenu(BuildContext context, SessionState state) {
  final s = context.appRead.s;
  showSheet<void>(
    context,
    title: s.t('menu'),
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MenuItem(
          icon: Icons.add_rounded,
          label: s.t('addExercise'),
          onTap: () {
            Navigator.of(sheet).pop();
            state.addExercise();
          },
        ),
        MenuItem(
          icon: Icons.sticky_note_2_outlined,
          label: s.t('workoutNote'),
          onTap: () {
            Navigator.of(sheet).pop();
            state.note();
          },
        ),
        MenuItem(
          icon: Icons.delete_outline_rounded,
          label: s.t('discardWorkout'),
          danger: true,
          onTap: () {
            Navigator.of(sheet).pop();
            state.discard();
          },
        ),
      ],
    ),
  );
}

void showExerciseMenu(BuildContext context, SessionState state, String entryId) {
  final s = context.appRead.s;
  final view = state.view;
  final entry = view == null ? null : findEntry(view, entryId);
  if (view == null || entry == null) return;
  final at = view.entries.indexWhere((other) => other.id == entryId);
  final canSwap = entry.sets.any((set) => set.done == null);
  void run(BuildContext sheet, VoidCallback action) {
    Navigator.of(sheet).pop();
    action();
  }

  showSheet<void>(
    context,
    title: entry.exercise.name,
    builder: (sheet) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!entry.skipped)
            MenuItem(
              icon: Icons.add_rounded,
              label: s.t('addSet'),
              onTap: () => run(sheet, () => state.addSet(entryId)),
            ),
          MenuItem(
            icon: Icons.sticky_note_2_outlined,
            label: s.t(entry.note.isEmpty ? 'addNote' : 'editNote'),
            onTap: () => run(sheet, () => state.note(entry: entryId)),
          ),
          MenuItem(
            icon: Icons.swap_horiz_rounded,
            label: s.t('swapEx'),
            onTap: canSwap ? () => run(sheet, () => state.swap(entryId)) : null,
          ),
          MenuItem(
            icon: Icons.skip_next_rounded,
            label: s.t(entry.skipped ? 'unskipEx' : 'skipEx'),
            onTap: () => run(sheet, () => state.skip(entryId)),
          ),
          MenuItem(
            icon: Icons.arrow_upward_rounded,
            label: s.t('moveUp'),
            onTap: at <= 0 ? null : () => run(sheet, () => state.move(entryId, -1)),
          ),
          MenuItem(
            icon: Icons.arrow_downward_rounded,
            label: s.t('moveDown'),
            onTap: at >= view.entries.length - 1
                ? null
                : () => run(sheet, () => state.move(entryId, 1)),
          ),
        ],
      ),
    ),
  );
}

void showSetMenu(BuildContext context, SessionState state, String setId) {
  final s = context.appRead.s;
  final view = state.view;
  final found = view == null ? null : findSet(view, setId);
  if (found == null) return;
  void run(BuildContext sheet, VoidCallback action) {
    Navigator.of(sheet).pop();
    action();
  }

  showSheet<void>(
    context,
    title: s.t('setOptions'),
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Muted('${found.entry.exercise.name} · ${setLabel(s, found.entry, found.set)}'),
        const SizedBox(height: 4),
        MenuItem(
          icon: Icons.add_rounded,
          label: s.t('addSetAfter'),
          onTap: () => run(sheet, () => state.addSet(found.entry.id, after: setId)),
        ),
        MenuItem(
          icon: Icons.sticky_note_2_outlined,
          label: s.t(found.set.note.isEmpty ? 'addSetNote' : 'editNote'),
          onTap: () => run(sheet, () => state.note(set: setId)),
        ),
        if (found.set.done != null)
          MenuItem(
            icon: Icons.undo_rounded,
            label: s.t('markNotDone'),
            onTap: () => run(sheet, () => state.clearSet(setId)),
          ),
        MenuItem(
          icon: Icons.delete_outline_rounded,
          label: s.t('removeSet'),
          danger: true,
          onTap: () => run(sheet, () => state.removeSet(setId)),
        ),
      ],
    ),
  );
}

/// A note typed by the lifter. Null when the sheet is closed.
Future<String?> askNote(BuildContext context, {required String title, required String text}) {
  return showSheet<String>(
    context,
    title: title,
    builder: (sheet) => _NoteSheet(text: text),
  );
}

/// Owns its text, so the text lives as long as the sheet, closing animation included.
class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.text});

  final String text;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 400,
          decoration: InputDecoration(hintText: s.t('notePh')),
        ),
        const SizedBox(height: 6),
        BigButton(
          label: s.t('saveNote'),
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
        ),
      ],
    );
  }
}

/// An exercise from the core's list, or a new one by the name typed.
Future<ExerciseName?> pickExercise(
  BuildContext context, {
  required String title,
  String? info,
  String? leaveOut,
}) {
  return showSheet<ExerciseName>(
    context,
    title: title,
    tall: true,
    builder: (sheet) => _ExercisePicker(info: info, leaveOut: leaveOut),
  );
}

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.info, required this.leaveOut});

  final String? info;
  final String? leaveOut;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final _search = TextEditingController();
  List<ExerciseName>? _found;
  Timer? _wait;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _find('');
  }

  @override
  void dispose() {
    _wait?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 150), () => _find(text));
  }

  Future<void> _find(String text) async {
    final app = context.appRead;
    final asked = ++_asked;
    final found = await app.attempt(() => app.core.exercises(text.trim()));
    if (found != null && mounted && asked == _asked) setState(() => _found = found);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final typed = _search.text.trim();
    final found = (_found ?? const <ExerciseName>[]).where((e) => e.id != widget.leaveOut).toList();
    final exact = found.any((e) => e.name.toLowerCase() == typed.toLowerCase());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.info != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: p.surfaceHi, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: p.accent),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.info!, style: const TextStyle(fontSize: 14))),
              ],
            ),
          ),
        TextField(
          key: const Key('exercise-search'),
          controller: _search,
          onChanged: (text) {
            setState(() {});
            _changed(text);
          },
          decoration: InputDecoration(
            hintText: s.t('searchEx'),
            prefixIcon: Icon(Icons.search_rounded, color: p.fgDim),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            children: [
              if (typed.isNotEmpty && !exact)
                MenuItem(
                  icon: Icons.add_rounded,
                  label: s.t('newExercise', {'name': typed}),
                  onTap: () =>
                      Navigator.of(context)
                          .pop(ExerciseName(id: ownExerciseId(typed), name: typed)),
                ),
              if (_found != null && found.isEmpty && typed.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Muted(s.t('noMatch'))),
                ),
              for (final exercise in found)
                Container(
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.borderSubtle)),
                  ),
                  child: MenuItem(
                    icon: Icons.fitness_center_rounded,
                    label: exercise.name,
                    onTap: () => Navigator.of(context).pop(exercise),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
