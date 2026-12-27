/// Starting a workout and opening one: Today, Plans, the shell's rest pill and a toast all
/// lead to the session this way.
library;

import 'package:material_ui/material_ui.dart';

import '../bridge/core.dart';
import '../features/session/session_screen.dart';
import 'ids.dart';
import 'state.dart';

/// Opens the session screen and reads Home again when the lifter comes back.
Future<void> openSession(BuildContext context, {required String id, WorkoutView? view}) async {
  final app = context.appRead;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SessionScreen(workoutId: id, initial: view),
    ),
  );
  await app.refreshHome();
}

/// Starts a workout of [day], of a day that was given back, or an empty one, and opens it. Taps while it starts do
/// nothing more.
class WorkoutStarter {
  bool _busy = false;

  /// [id] is given when trying again, so the core starts one workout.
  Future<void> start(BuildContext context, {int? day, DayPlace? released, String? id}) async {
    if (_busy) return;
    _busy = true;
    try {
      final app = context.appRead;
      final made = id ?? newId();
      final view = await app.attempt(
        () => released == null
            ? app.core.startWorkout(id: made, day: day)
            : app.core.startReleased(id: made, at: released),
        retry: () {
          if (context.mounted) start(context, day: day, released: released, id: made);
        },
      );
      if (view != null && context.mounted) await openSession(context, id: made, view: view);
    } finally {
      _busy = false;
    }
  }
}
