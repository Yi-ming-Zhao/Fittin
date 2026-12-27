/// Fills the core of a `?demo=` preview through the core's own demo request.
library;

import 'dart:async';
import 'dart:typed_data';

import '../bridge/core.dart';
import '../platform/platform.dart';
import 'preview.dart';

/// `?demo=next&loading=1`: what a screen asks for itself never comes, so its loading state
/// stays and can be looked at. The first screen's own data still comes.
/// With `&failing=1` the same requests are refused, for the error states.
class LoadingChannel implements CoreChannel {
  LoadingChannel(this._real, {this.failing = false});

  final CoreChannel _real;
  final bool failing;

  @override
  Future<Uint8List> send(Uint8List request) => switch (Request.bincodeDeserialize(request)) {
    RequestDay() ||
    RequestHistory() ||
    RequestMonths() ||
    RequestWorkout() ||
    RequestPrograms() ||
    RequestProgram() ||
    RequestProgress() ||
    RequestExerciseProgress() ||
    RequestMilestoneFeed() ||
    RequestVolume() ||
    RequestMuscleLoad() ||
    RequestWorkSets() ||
    RequestTrainingDays() ||
    RequestWorkoutsBetween() =>
      failing
          ? Future.value(
              const ResponseFailed(value: FailureStorage(detail: 'preview')).bincodeSerialize(),
            )
          : Completer<Uint8List>().future,
    _ => _real.send(request),
  };

  @override
  Future<void> close() => _real.close();
}

/// The workout the core's demo leaves open.
const _open = 'demo-today';

Future<void> fillDemo(Demo demo, Core core, Device device) async {
  if (demo == Demo.empty) return;
  final now = DateTime.now();
  final ms = now.millisecondsSinceEpoch;
  await core.ask(RequestDemo(now: ms.toDouble(), offsetMinutes: now.timeZoneOffset.inMinutes));
  if (demo == Demo.next) {
    await core.ask(
      const RequestCommand(workout: _open, id: 'demo-put-away', changes: [ChangeDiscard()]),
    );
    return;
  }
  // The core's last set is a minute old, so its rest is still running.
  device.prefs['rest'] = {'workout': _open, 'end': ms + 120000, 'seconds': 180};
}
