/// Fills the core of a `?demo=` preview through the core's own demo request.
library;

import 'dart:async';
import 'dart:typed_data';

import '../bridge/core.dart';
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
    RequestExercises() ||
    RequestExercise() ||
    RequestMilestones() ||
    RequestGyms() ||
    RequestData() ||
    RequestBackups() ||
    RequestProgress() ||
    RequestExerciseProgress() ||
    RequestMilestoneFeed() ||
    RequestVolume() ||
    RequestMuscleLoad() ||
    RequestWorkSets() ||
    RequestTrainingDays() ||
    RequestReviewPeriod() ||
    RequestRelativeIntensity() ||
    RequestReviewQueue() ||
    RequestWorkoutsBetween() ||
    RequestBody() ||
    RequestPhotos() ||
    RequestCardio() ||
    RequestCardioActivities() ||
    RequestCardioWeeks() ||
    RequestCardioRecords() ||
    RequestCardioRecord() ||
    RequestRoute() ||
    RequestRoutes() =>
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

/// Two gyms and an exercise of the lifter's own.
Future<void> _fillMe(Core core) async {
  const unit = WeightUnitKg();
  Weight kg(double value) => Weight(value: value, unit: unit);
  final usual = (await core.gyms()).first.form;
  final gym = usual.copyWith(
    name: 'Iron House',
    bars: [
      BarForm(id: 'bar', name: 'Power bar', weight: kg(20), exercises: const []),
      BarForm(
        id: 'bar:2',
        name: 'Deadlift bar',
        weight: kg(20),
        exercises: const [ExerciseName(id: 'deadlift', name: 'Deadlift')],
      ),
    ],
    plates: [
      for (final (size, pairs) in const [
        (25.0, 8), (20.0, 4), (15.0, 2), (10.0, 4), (5.0, 4), (2.5, 2), (1.25, 2), //
      ])
        PlatePairs(plate: kg(size), pairs: pairs),
    ],
    dumbbells: [
      WeightRow(first: kg(1), last: kg(10), step: kg(1)),
      WeightRow(first: kg(12.5), last: kg(50), step: kg(2.5)),
    ],
    kettlebells: [WeightRow(first: kg(8), last: kg(32), step: kg(4))],
  );
  await core.saveGym('gym:demo', gym);
  await core.saveGym(
    'gym:garage',
    gym.copyWith(
      name: 'Garage',
      bars: [gym.bars.first],
      dumbbells: const [],
      kettlebells: const [],
    ),
  );
  await core.useGym('gym:demo');
  final squat = (await core.exercise('safety_bar_squat')).form;
  await core.saveExercise(
    'user-exercise:demo',
    squat.copyWith(nameEn: 'Safety Bar Pin Squat', nameZh: '安全杠架上深蹲'),
    copiedFrom: 'safety_bar_squat',
  );
}

Future<void> fillDemo(Demo demo, Core core) async {
  if (demo == Demo.empty) return;
  final now = DateTime.now();
  final ms = now.millisecondsSinceEpoch;
  await core.ask(RequestDemo(now: ms.toDouble(), offsetMinutes: now.timeZoneOffset.inMinutes));
  await dressDemo(demo, core);
}

/// What the app adds to the core's made-up lifter.
Future<void> dressDemo(Demo demo, Core core) async {
  await _fillMe(core);
  if (demo == Demo.next) {
    await core.ask(
      const RequestCommand(workout: _open, id: 'demo-put-away', changes: [ChangeDiscard()]),
    );
  }
}
