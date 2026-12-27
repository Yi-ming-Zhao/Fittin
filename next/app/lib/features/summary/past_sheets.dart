/// What can be done with a workout of the past as a whole: move it to when it really was,
/// or delete it, with or without giving its day back to the program.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/month_grid.dart';
import 'correct_sheet.dart';
import 'summary_strings.dart';

/// Whether the workout was started from a day of a program.
bool ofProgram(WorkoutView view) =>
    view.title.isNotEmpty || view.entries.any((entry) => entry.planned);

// ---- Delete ----

/// Answers true when the workout is gone. The app says how to get it back.
Future<bool> showDeleteWorkout(BuildContext context, WorkoutView view) async {
  final s = context.appRead.s;
  final gone = await showFittinSheet<bool>(
    context,
    title: s.su('putAwayQ'),
    eyebrow: '${workoutTitle(s, view.title)} · ${dateText(s, view.startedAt)}',
    builder: (_) => SingleChildScrollView(child: _Delete(view: view)),
  );
  return gone ?? false;
}

class _Delete extends StatefulWidget {
  const _Delete({required this.view});

  final WorkoutView view;

  @override
  State<_Delete> createState() => _DeleteState();
}

class _DeleteState extends State<_Delete> {
  /// What the program would do differently when it gets the day back; null until it is read.
  List<Difference>? _release;
  bool _busy = false;

  /// Made once, so "Try again" deletes once.
  final _id = newId();

  @override
  void initState() {
    super.initState();
    if (ofProgram(widget.view)) _read();
  }

  Future<void> _read() async {
    final app = context.appRead;
    final found = await app.attempt(() => app.core.previewRelease(widget.view.id));
    if (mounted) setState(() => _release = found);
  }

  Future<void> _delete({required bool release}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.appRead;
    final workout = widget.view.id;
    final gone = await app.attempt(
      () => release
          ? app.core.releaseWorkout(workout: workout, id: _id)
          : app.core.commandKeeping(workout: workout, id: _id, changes: [const ChangeDiscard()]),
      retry: again(() => _delete(release: release)),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (gone != null) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final body = Text(s.su('putAwayBody'), style: type.body.copyWith(color: t.fgDim));
    if (!ofProgram(widget.view)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          body,
          const SizedBox(height: Space.x5),
          SecondaryButton(
            key: const Key('delete-only'),
            label: s.su('putAwayYes'),
            danger: true,
            onPressed: _busy ? null : () => _delete(release: false),
          ),
        ],
      );
    }
    final release = _release;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        const SizedBox(height: Space.x5),
        _Way(
          key: const Key('delete-release'),
          icon: Icons.event_repeat_rounded,
          title: s.su('deleteRelease'),
          body: s.su('deleteReleaseSub'),
          lines: [
            for (final difference in release ?? const <Difference>[]) differenceText(s, difference),
          ],
          onTap: _busy ? null : () => _delete(release: true),
        ),
        const SizedBox(height: Space.cardGap),
        _Way(
          key: const Key('delete-only'),
          icon: Icons.delete_outline_rounded,
          title: s.su('deleteOnly'),
          body: s.su('deleteOnlySub'),
          onTap: _busy ? null : () => _delete(release: false),
        ),
      ],
    );
  }
}

/// One of the two ways to delete, with what it does to the program.
class _Way extends StatelessWidget {
  const _Way({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.lines = const [],
    required this.onTap,
  });

  final IconData icon;
  final String title, body;
  final List<String> lines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      onTap: onTap,
      padding: const EdgeInsets.all(Space.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: t.danger),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.heading.copyWith(fontSize: 16)),
                const SizedBox(height: Space.x1),
                Text(body, style: type.label.copyWith(fontWeight: FontWeight.w400)),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.x1),
                    child: Text(
                      line,
                      style: type.label.copyWith(
                        color: t.fg,
                        fontFeatures: type.numInline.fontFeatures,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---- When it was ----

/// Answers the moved workout, or null when it stays where it was.
Future<WorkoutView?> showWhen(BuildContext context, WorkoutView view) {
  final s = context.appRead.s;
  return showFittinSheet<WorkoutView>(
    context,
    title: s.su('whenTitle'),
    eyebrow: workoutTitle(s, view.title),
    builder: (_) => SingleChildScrollView(child: _When(view: view)),
  );
}

class _When extends StatefulWidget {
  const _When({required this.view});

  final WorkoutView view;

  @override
  State<_When> createState() => _WhenState();
}

class _WhenState extends State<_When> {
  late DateTime _start = at(widget.view.startedAt);
  late DateTime _month = monthOf(_start);
  final _today = DateTime.now();

  List<Difference>? _differences;
  int _asked = 0;
  bool _busy = false;
  final _id = newId();

  DateTime get _day => DateTime(_start.year, _start.month, _start.day);
  bool get _future => _start.isAfter(DateTime.now());

  /// Null while it is when it was.
  List<Change>? get _changes => _start == at(widget.view.startedAt)
      ? null
      : [ChangeStartedAt(at: _start.millisecondsSinceEpoch.toDouble())];

  void _move(DateTime start) {
    setState(() {
      _start = start;
      _differences = null;
    });
    final changes = _changes;
    if (changes == null || _future) return;
    final asked = ++_asked;
    final app = context.appRead;
    unawaited(
      app
          .attempt(
            () => app.core.preview(workout: widget.view.id, changes: changes),
            retry: again(() => _move(_start)),
          )
          .then((found) {
            if (mounted && asked == _asked && found != null) setState(() => _differences = found);
          }),
    );
  }

  void _onDay(DateTime day) =>
      _move(DateTime(day.year, day.month, day.day, _start.hour, _start.minute));

  /// The hour and the minute turn around on their own: the day stays as it was chosen.
  void _hour(int by) => _move(
    DateTime(_start.year, _start.month, _start.day, (_start.hour + by) % 24, _start.minute),
  );

  /// To the next five minutes in that direction.
  void _minute(int by) {
    final minute = _start.minute;
    final next = by > 0 ? (minute ~/ 5 + 1) * 5 : ((minute + 4) ~/ 5 - 1) * 5;
    _move(DateTime(_start.year, _start.month, _start.day, _start.hour, next % 60));
  }

  Future<void> _save({required bool keep}) async {
    final changes = _changes;
    if (changes == null || _busy) return;
    setState(() => _busy = true);
    final app = context.appRead;
    final workout = widget.view.id;
    final moved = await app.attempt(
      () => keep
          ? app.core.commandKeeping(workout: workout, id: _id, changes: changes)
          : app.core.command(workout: workout, id: _id, changes: changes),
      retry: again(() => _save(keep: keep)),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (moved != null) Navigator.of(context).pop(moved);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final today = DateTime(_today.year, _today.month, _today.day);
    final differences = _differences;
    final quiet = type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400);
    String two(int n) => n.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonthGrid(
          month: _month,
          last: monthOf(today),
          onMonth: (month) => setState(() => _month = month),
          cell: (day) => DayCell(
            key: Key('when-${day.year}-${day.month}-${day.day}'),
            day: day,
            fill: day == _day ? t.accent : null,
            ink: day == _day ? t.accentInk : null,
            today: day == today,
            selected: false,
            label: longDateText(s, day),
            onTap: day.isAfter(today) ? null : () => _onDay(day),
          ),
        ),
        const SizedBox(height: Space.x4),
        FittinStepper(
          key: const Key('when-hour'),
          size: NumSize.stat,
          value: two(_start.hour),
          unit: s.su('hourUnit'),
          minusLabel: s.su('hourLess'),
          plusLabel: s.su('hourMore'),
          onMinus: () => _hour(-1),
          onPlus: () => _hour(1),
        ),
        const SizedBox(height: Space.x2),
        FittinStepper(
          key: const Key('when-minute'),
          size: NumSize.stat,
          value: two(_start.minute),
          unit: s.su('minuteUnit'),
          minusLabel: s.su('minuteLess'),
          plusLabel: s.su('minuteMore'),
          onMinus: () => _minute(-1),
          onPlus: () => _minute(1),
        ),
        const SizedBox(height: Space.x4),
        Text(
          _future ? s.su('whenFuture') : s.su('whenHelp'),
          key: const Key('when-help'),
          style: quiet.copyWith(color: _future ? t.danger : null),
        ),
        if (differences != null && differences.isNotEmpty) ...[
          const SizedBox(height: Space.x3),
          WouldChange(
            key: const Key('would-change'),
            text: '${s.t('wouldChange')}:',
            lines: [for (final difference in differences) differenceText(s, difference)],
          ),
        ],
        const SizedBox(height: Space.x4),
        PrimaryButton(
          key: const Key('when-save'),
          label: s.su('whenSave'),
          onPressed: _changes == null || _future || differences == null || _busy
              ? null
              : () => _save(keep: false),
        ),
        if (differences != null && differences.isNotEmpty) ...[
          const SizedBox(height: Space.x2),
          SecondaryButton(
            key: const Key('keep-loads'),
            label: s.t('keepLoads'),
            onPressed: _busy ? null : () => _save(keep: true),
          ),
          const SizedBox(height: Space.x2),
          Text(s.su('whenKeepSub'), textAlign: TextAlign.center, style: quiet),
        ],
      ],
    );
  }
}
