/// The app's side of the bridge to the Rust core. Screens use [Core]; nothing else in the
/// app knows about bytes, threads or workers.
library;

import 'dart:typed_data';

import 'package:fittin_api/fittin_api.dart';

export 'package:fittin_api/fittin_api.dart';

export 'core_me.dart';
export 'core_sync.dart';

/// Carries one encoded request to the core and brings back its encoded response.
abstract interface class CoreChannel {
  /// Throws [CoreUnavailable] when the core cannot be reached.
  Future<Uint8List> send(Uint8List request);

  /// Closes the database. Requests still waiting fail with [CoreUnavailable].
  Future<void> close();
}

/// The core cannot be reached: it did not start, or the channel is closed. In a browser
/// this is also what happens when the app is already open in another tab.
class CoreUnavailable implements Exception {
  const CoreUnavailable(this.detail);
  final String detail;

  @override
  String toString() => 'CoreUnavailable: $detail';
}

/// The core answered that it could not do what was asked.
class CoreFailed implements Exception {
  const CoreFailed(this.failure);
  final Failure failure;

  @override
  String toString() => 'CoreFailed: $failure';
}

class Core {
  Core(this._channel);

  final CoreChannel _channel;

  /// Requests sent and not yet answered. Tests wait for it to be 0.
  int get pending => _pending;
  int _pending = 0;

  /// Hears of every request, after it was answered: the account looks for what is new then.
  void Function(Request request)? onAnswered;

  /// Sends [request]. A failure answer is thrown as [CoreFailed].
  Future<Response> ask(Request request) async {
    _pending++;
    try {
      final bytes = await _channel.send(request.bincodeSerialize());
      final response = Response.bincodeDeserialize(bytes);
      if (response is ResponseFailed) throw CoreFailed(response.value);
      onAnswered?.call(request);
      return response;
    } finally {
      _pending--;
    }
  }

  Future<About> about() async => (await _expect<ResponseAbout>(const RequestAbout())).value;

  Future<Settings> settings() async =>
      (await _expect<ResponseSettings>(const RequestSettings())).value;

  Future<Settings> setUnit(WeightUnit unit) async =>
      (await _expect<ResponseSettings>(RequestSetUnit(unit: unit))).value;

  /// `en` or `zh`: the language of the names the core sends from now on.
  Future<Settings> setLanguage(String language) async =>
      (await _expect<ResponseSettings>(RequestSetLanguage(language: language))).value;

  Future<BarLoad> loadBar(Weight wanted) async =>
      (await _expect<ResponseBarLoad>(RequestLoadBar(wanted: wanted))).value;

  Future<Home> home() async => (await _expect<ResponseHome>(const RequestHome())).value;

  Future<List<ProgramCard>> programs() async =>
      (await _expect<ResponsePrograms>(const RequestPrograms())).value;

  /// The whole program, for its page.
  Future<ProgramView> program(String id) async =>
      (await _expect<ResponseProgram>(RequestProgram(id: id))).value;

  Future<Setup> setup(String program) async =>
      (await _expect<ResponseSetup>(RequestSetup(program: program))).value;

  /// [id] is made by the app, so asking twice starts one run. [weights] are the first
  /// weights the lifter confirmed or changed; the others come from the program.
  Future<Home> startRun({
    required String id,
    required String program,
    required List<LiftMax> maxes,
    List<TrackWeight> weights = const [],
  }) async => (await _expect<ResponseHome>(
    RequestStartRun(id: id, program: program, maxes: maxes, weights: weights),
  )).value;

  Future<Home> endRun(String run) async =>
      (await _expect<ResponseHome>(RequestEndRun(run: run))).value;

  /// Leaves out a day of the current week: no workout, and no weight changes.
  Future<Home> skipDay({required String id, required int day}) async =>
      (await _expect<ResponseHome>(RequestSkipDay(id: id, day: day))).value;

  /// Starts the workout of a day that was given back.
  Future<WorkoutView> startReleased({required String id, required DayPlace at}) async =>
      (await _expect<ResponseWorkout>(RequestStartReleased(id: id, at: at))).value;

  /// Leaves out a day that was given back, for good.
  Future<Home> skipReleased({required String id, required DayPlace at}) async =>
      (await _expect<ResponseHome>(RequestSkipReleased(id: id, at: at))).value;

  Future<PlannedDay> day(int day) async => (await _expect<ResponseDay>(RequestDay(day: day))).value;

  /// A day of the current week, or an empty workout when [day] is null.
  Future<WorkoutView> startWorkout({required String id, int? day}) async =>
      (await _expect<ResponseWorkout>(RequestStartWorkout(id: id, day: day))).value;

  Future<WorkoutView> workout(String id) async =>
      (await _expect<ResponseWorkout>(RequestWorkout(id: id))).value;

  /// Changes done and undone together. [id] is made by the app, so sending the same
  /// command twice does it once.
  Future<WorkoutView> command({
    required String workout,
    required String id,
    required List<Change> changes,
  }) async =>
      (await _expect<ResponseWorkout>(RequestCommand(workout: workout, id: id, changes: changes)))
          .value;

  /// Finished workouts, newest first, started before [before].
  Future<List<WorkoutCard>> history({double? before, int limit = 30}) async =>
      (await _expect<ResponseHistory>(RequestHistory(before: before, limit: limit))).value;

  /// Finished workouts by month, newest first, in the device's time zone.
  Future<List<MonthView>> months() async => (await _expect<ResponseMonths>(
    RequestMonths(offsetMinutes: DateTime.now().timeZoneOffset.inMinutes),
  )).value;

  Future<List<WorkoutCard>> discarded() async =>
      (await _expect<ResponseHistory>(const RequestDiscarded())).value;

  Future<Home> decide({required String id, required String proposal, required bool accept}) async =>
      (await _expect<ResponseHome>(RequestDecide(id: id, proposal: proposal, accept: accept)))
          .value;

  Future<Home> setMax({required String id, required String lift, required Weight max}) async =>
      (await _expect<ResponseHome>(RequestSetMax(id: id, lift: lift, max: max))).value;

  /// The weight the gym can make for [exercise]: the nearest, or the next heavier or
  /// lighter one.
  Future<Loaded> load({
    required String exercise,
    required Weight wanted,
    required Pick pick,
  }) async =>
      (await _expect<ResponseLoaded>(RequestLoad(exercise: exercise, wanted: wanted, pick: pick)))
          .value;

  /// Whether the weight [typed] for [set] is probably a slip. Null: nothing to ask.
  Future<UnusualWeight?> checkWeight({
    required String workout,
    required String set,
    required Weight typed,
  }) async => (await _expect<ResponseWeightCheck>(
    RequestCheckWeight(workout: workout, set: set, typed: typed),
  )).value;

  /// How the lifter sets up for the exercise of [entry] in the gym they are in now. An empty
  /// [text] takes it away.
  Future<WorkoutView> saveSetup({
    required String workout,
    required String entry,
    required String text,
  }) async =>
      (await _expect<ResponseWorkout>(RequestSaveSetup(workout: workout, entry: entry, text: text)))
          .value;

  /// The exercises that fit [query] by name or alias, the ones used lately first.
  Future<List<ExerciseCard>> exercises(
    String query, {
    EquipmentKind? equipment,
    Muscle? muscle,
  }) async => (await _expect<ResponseExercises>(
    RequestExercises(query: query, equipment: equipment, muscle: muscle),
  )).value;

  /// The exercises to choose from before anything is searched. For a swap of the exercise
  /// [insteadOf] the ones like it come first.
  Future<List<Choices>> choices({String? insteadOf}) async =>
      (await _expect<ResponseChoices>(RequestChoices(insteadOf: insteadOf))).value;

  /// What these changes to a finished workout would change in the program, making none.
  Future<List<Difference>> preview({
    required String workout,
    required List<Change> changes,
  }) async =>
      (await _expect<ResponsePreview>(RequestPreview(workout: workout, changes: changes))).value;

  /// Like [command], and the program keeps the loads it has now.
  Future<WorkoutView> commandKeeping({
    required String workout,
    required String id,
    required List<Change> changes,
  }) async => (await _expect<ResponseWorkout>(
    RequestCommandKeeping(workout: workout, id: id, changes: changes),
  )).value;

  /// The rest the lifter always takes with [exercise], in seconds; null for what the
  /// program says. For workouts started from now on.
  Future<Settings> setRest(String exercise, int? seconds) async =>
      (await _expect<ResponseSettings>(RequestSetRest(exercise: exercise, seconds: seconds))).value;

  /// What deleting a workout and giving its day back would change in the program.
  Future<List<Difference>> previewRelease(String workout) async =>
      (await _expect<ResponsePreview>(RequestPreviewRelease(workout: workout))).value;

  Future<WorkoutView> releaseWorkout({required String workout, required String id}) async =>
      (await _expect<ResponseWorkout>(RequestReleaseWorkout(workout: workout, id: id))).value;

  Future<List<BackupCard>> backups() async =>
      (await _expect<ResponseBackups>(const RequestBackups())).value;

  Future<List<BackupCard>> makeBackup() async =>
      (await _expect<ResponseBackups>(const RequestMakeBackup())).value;

  Future<Home> restoreBackup(String name) async =>
      (await _expect<ResponseHome>(RequestRestoreBackup(name: name))).value;

  // ---- Progress ----

  static int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  /// The first page of the progress.
  Future<Progress> progress() async =>
      (await _expect<ResponseProgress>(RequestProgress(offsetMinutes: _offset))).value;

  Future<ExerciseProgress> exerciseProgress(String exercise) async =>
      (await _expect<ResponseExerciseProgress>(
        RequestExerciseProgress(exercise: exercise, offsetMinutes: _offset),
      )).value;

  /// Every step forward of the milestone lifts, newest first.
  Future<List<Milestone>> milestoneFeed() async =>
      (await _expect<ResponseMilestoneFeed>(RequestMilestoneFeed(offsetMinutes: _offset))).value;

  /// The lifter has looked at them: none is new any more.
  Future<List<Milestone>> milestonesSeen() async =>
      (await _expect<ResponseMilestoneFeed>(RequestMilestonesSeen(offsetMinutes: _offset))).value;

  Future<List<VolumeWeek>> volume(VolumeBy by) async =>
      (await _expect<ResponseVolume>(RequestVolume(by: by, offsetMinutes: _offset))).value;

  Future<MuscleLoad> muscleLoad(int days) async =>
      (await _expect<ResponseMuscleLoad>(RequestMuscleLoad(days: days, offsetMinutes: _offset)))
          .value;

  /// The sets of [exercise] a number of the volume or the muscles is made of.
  Future<List<ExerciseDay>> workSets(String exercise, List<String> workouts) async =>
      (await _expect<ResponseWorkSets>(RequestWorkSets(exercise: exercise, workouts: workouts)))
          .value;

  Future<TrainingDays> trainingDays() async =>
      (await _expect<ResponseTrainingDays>(RequestTrainingDays(offsetMinutes: _offset))).value;

  /// The weeks of cardio that belong to [volume] by week, the oldest first.
  Future<List<CardioWeekView>> cardioWeeks() async =>
      (await _expect<ResponseCardioWeeks>(RequestCardioWeeks(offsetMinutes: _offset))).value;

  /// The newest first, begun before [before].
  Future<List<CardioCard>> cardioRecords({double? before, int limit = 30}) async =>
      (await _expect<ResponseCardioRecords>(RequestCardioRecords(before: before, limit: limit)))
          .value;

  Future<List<WorkoutCard>> workoutsBetween(Date first, Date last) async =>
      (await _expect<ResponseHistory>(
        RequestWorkoutsBetween(first: first, last: last, offsetMinutes: _offset),
      )).value;

  /// Some days next to as many days before them.
  Future<PeriodReview> reviewPeriod(Date first, Date last, ReviewedOnly? only) async =>
      (await _expect<ResponsePeriodReview>(
        RequestReviewPeriod(first: first, last: last, only: only, offsetMinutes: _offset),
      )).value;

  /// The sets of an exercise against a measured [max], which is used for this answer only.
  Future<IntensityReview> relativeIntensity(
    Date first,
    Date last,
    ReviewedOnly only,
    Weight max,
    double atLeast,
  ) async => (await _expect<ResponseIntensityReview>(
    RequestRelativeIntensity(
      first: first,
      last: last,
      only: only,
      max: max,
      atLeast: atLeast,
      offsetMinutes: _offset,
    ),
  )).value;

  Future<ReviewQueue> reviewQueue(QueueFilter show) async =>
      (await _expect<ResponseReviewQueue>(RequestReviewQueue(show: show))).value;

  /// Marks sets as looked at; without [keys] all that [show] has.
  Future<ReviewQueue> markReviewed(List<String>? keys, QueueFilter show) async =>
      (await _expect<ResponseReviewQueue>(RequestMarkReviewed(keys: keys, show: show))).value;

  Future<Settings> setFormula(Formula formula) async =>
      (await _expect<ResponseSettings>(RequestSetFormula(formula: formula))).value;

  Future<void> close() => _channel.close();

  Future<T> _expect<T extends Response>(Request request) async {
    final response = await ask(request);
    if (response is T) return response;
    throw StateError('${request.runtimeType} was answered with ${response.runtimeType}');
  }
}
