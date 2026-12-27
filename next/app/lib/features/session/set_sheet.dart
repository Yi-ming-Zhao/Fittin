/// Everything that is not "log this set", behind the ⋯ of the dock: what can be done with
/// the set as a grid, and a short list for the workout.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_details.dart';
import '../../widgets/set_sheets.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import '../../widgets/warm_up_switch.dart';
import '../video/set_video_sheet.dart';
import 'session_screen.dart';
import 'session_sheets.dart';

/// The sheet of the current set and the workout; without a current set the tiles that need
/// one are dimmed.
Future<void> showSetSheet(BuildContext context, SessionState state) {
  final s = context.appRead.s;
  final view = state.view;
  if (view == null) return Future.value();
  final now = state.current;
  final entry = state.shownEntry;
  return showFittinSheet<void>(
    context,
    title: now == null ? s.ss('menuWorkout') : setLabel(s, now.entry, now.set),
    eyebrow: entry == null ? workoutTitle(s, view.title) : entry.exercise.name,
    builder: (sheet) => _SetSheet(state: state, view: view, now: now, entry: entry, sheet: sheet),
  );
}

class _SetSheet extends StatelessWidget {
  const _SetSheet({
    required this.state,
    required this.view,
    required this.now,
    required this.entry,
    required this.sheet,
  });

  final SessionState state;
  final WorkoutView view;
  final Found? now;
  final EntryView? entry;
  final BuildContext sheet;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final set = now?.set;
    final entry = this.entry;
    final done = set?.done != null;
    final skipped = set != null && isSkipped(set);
    final added = set != null && set.planned == null;
    // The set the drops and the rest belong to: this one, or the one just done, as with the RPE.
    final behind = done ? now : findSet(view, state.app.rest?.set);
    final told = behind?.set.done != null && behind!.set.role is RoleWork ? behind : null;
    final openWarmUps = [
      for (final one in entry?.sets ?? const <SetView>[])
        if (one.role is RoleWarmup && isOpen(one)) one.id,
    ];
    ActionTile tile(
      String key,
      IconData icon,
      String label,
      VoidCallback? run, {
      bool active = false,
    }) => ActionTile(
      key: Key('tile-$key'),
      icon: icon,
      label: s.ss(label),
      active: active,
      onTap: run == null
          ? null
          : () {
              Navigator.of(sheet).pop();
              run();
            },
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActionGrid(
            tiles: [
              if (skipped)
                tile('skip', Icons.undo_rounded, 'tileUnskip', () => state.unskipSet(set.id))
              else
                tile(
                  'skip',
                  Icons.redo_rounded,
                  'tileSkip',
                  set == null || done ? null : state.skip,
                ),
              tile(
                'add',
                Icons.add_rounded,
                'tileAdd',
                entry == null ? null : () => state.addSet(entry.id, after: set?.id),
              ),
              tile(
                'note',
                Icons.sticky_note_2_outlined,
                'tileNote',
                set == null ? null : () => state.note(set: set.id),
                active: set != null && set.note.isNotEmpty,
              ),
              if (done || !added)
                tile(
                  'clear',
                  Icons.remove_done_rounded,
                  'tileNotDone',
                  done ? () => state.clearSet(set!.id) : null,
                )
              else
                tile(
                  'clear',
                  Icons.delete_outline_rounded,
                  'tileRemove',
                  () => state.removeSet(set.id),
                ),
              tile(
                'last',
                Icons.history_rounded,
                'lastTitle',
                entry == null || entry.lastTime.isEmpty
                    ? null
                    : () => state.showLastTimeOf(entry.id),
              ),
              // A set of the program has a reason; one the lifter added has a role to choose.
              if (added)
                set.role is RoleWarmup
                    ? tile(
                        'role',
                        Icons.fitness_center_rounded,
                        'tileWork',
                        () => state.setRole(set.id, const RoleWork()),
                      )
                    : tile(
                        'role',
                        Icons.local_fire_department_outlined,
                        'tileWarm',
                        () => state.setRole(set.id, const RoleWarmup()),
                      )
              else
                tile(
                  'why',
                  Icons.help_outline_rounded,
                  'tileWhy',
                  set?.planned == null ? null : () => state.showWhyOf(set!.id),
                ),
              tile(
                'replace',
                Icons.swap_horiz_rounded,
                'replaceShort',
                entry == null || firstOpen(entry) == null ? null : () => state.swap(entry.id),
              ),
              tile(
                'exercises',
                Icons.format_list_bulleted_rounded,
                'exercises',
                view.entries.isEmpty ? null : () => showExercises(state.context, state),
              ),
            ],
          ),
          if (entry != null) ...[
            const SizedBox(height: Space.x4),
            MenuLines(
              sheet: sheet,
              lines: [
                menuLine(
                  Icons.tune_rounded,
                  s.ss('setup'),
                  () => state.setup(entry.id),
                  sub: entry.setup.isEmpty ? s.ss('setupSub') : entry.setup,
                ),
              ],
            ),
          ],
          if (told != null) ...[
            SectionLabel(
              done ? s.ss('menuSet') : s.ss('justDone', {'set': setLabel(s, told.entry, told.set)}),
              top: Space.x5,
            ),
            SetDetailRows(
              drops: told.set.drops,
              observed: told.set.observed,
              onDrops: () {
                Navigator.of(sheet).pop();
                state.drops(told.set.id);
              },
              onObserved: () {
                Navigator.of(sheet).pop();
                state.observe(told.set.id);
              },
              more: SetVideoRow(
                workout: view.id,
                set: told.set.id,
                title: '${told.entry.exercise.name} · ${setLabel(s, told.entry, told.set)}',
              ),
            ),
          ],
          if (set != null && set.role is RoleWarmup) ...[
            const SizedBox(height: Space.x4),
            WarmUpSwitch(exercise: entry!.exercise.id),
            if (openWarmUps.isNotEmpty) ...[
              const SizedBox(height: Space.x2),
              MenuLines(
                sheet: sheet,
                lines: [
                  menuLine(
                    Icons.redo_rounded,
                    s.ss('warmUpsDrop'),
                    () => state.removeSets(openWarmUps),
                  ),
                ],
              ),
            ],
          ],
          SectionLabel(s.ss('menuWorkout'), top: Space.x5),
          MenuLines(
            sheet: sheet,
            lines: [
              menuLine(Icons.add_rounded, s.t('addExercise'), state.addExercise),
              menuLine(
                Icons.sticky_note_2_outlined,
                s.t('workoutNote'),
                state.note,
                sub: view.note.isEmpty ? null : view.note,
              ),
              menuLine(Icons.calculate_outlined, s.ss('convertLine'), state.convert),
            ],
          ),
          const SizedBox(height: Space.x4),
          StatefulBuilder(
            builder: (context, redraw) => FittinSegmented<LogMode>(
              value: state.mode,
              options: [(LogMode.card, s.ss('modeCard')), (LogMode.classic, s.ss('modeClassic'))],
              onChanged: (mode) {
                state.setMode(mode);
                redraw(() {});
              },
            ),
          ),
          const SizedBox(height: Space.x4),
          _Habits(app: state.app),
          // Apart from the harmless rows, at the end; it asks once more.
          const SizedBox(height: Space.x4),
          MenuLines(
            sheet: sheet,
            lines: [
              menuLine(
                Icons.delete_outline_rounded,
                s.t('discardWorkout'),
                state.discard,
                danger: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// How the lifter likes to train on this phone, in every workout.
class _Habits extends StatelessWidget {
  const _Habits({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final s = app.s;
      return RowGroup(
        children: [
          SwitchRow(
            key: const Key('auto-rest'),
            icon: Icons.timer_outlined,
            label: s.ss('autoRest'),
            sub: s.ss('autoRestSub'),
            value: app.autoRest,
            onChanged: app.setAutoRest,
          ),
          SwitchRow(
            key: const Key('keep-awake'),
            icon: Icons.light_mode_outlined,
            label: s.ss('keepAwake'),
            value: app.keepsAwake,
            onChanged: app.setKeepsAwake,
          ),
          SwitchRow(
            key: const Key('rate-first'),
            icon: Icons.visibility_off_outlined,
            label: s.ss('rateFirst'),
            sub: s.ss('rateFirstSub'),
            value: app.ratesFirst,
            onChanged: app.setRatesFirst,
          ),
        ],
      );
    },
  );
}
