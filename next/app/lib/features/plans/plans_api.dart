/// What only the Plans tab asks the core.
library;

import '../../bridge/core.dart';

extension PlansCore on Core {
  // ---- The start ----

  /// The days of week 1 as a run with these maxes would suggest them. Nothing is saved.
  Future<List<PlannedDay>> startPreview(
    String program,
    List<LiftMax> maxes, {
    List<TrackWeight> weights = const [],
  }) async {
    final response = await ask(
      RequestStartPreview(program: program, maxes: maxes, weights: weights),
    );
    return (response as ResponseStartPreview).value;
  }

  /// The first weight of every track, and where it is from.
  Future<List<FirstWeight>> startReview(
    String program,
    List<LiftMax> maxes,
    List<TrackWeight> weights,
  ) async => (await ask(
    RequestStartReview(program: program, maxes: maxes, weights: weights),
  ) as ResponseStartReview).value;

  Future<Weight> fiveRepMax(Weight oneRepMax) async =>
      (await ask(RequestFiveRepMax(oneRepMax: oneRepMax)) as ResponseWeight).value;

  Future<Home> resumeRun(String run) async =>
      (await ask(RequestResumeRun(run: run)) as ResponseHome).value;

  // ---- Programs of the lifter ----

  Future<SavedProgram> copyProgram(String id, {required String newId}) async =>
      (await ask(RequestCopyProgram(id: id, newId: newId)) as ResponseSavedProgram).value;

  Future<SavedProgram> renameProgram(String id, String name) async =>
      (await ask(RequestRenameProgram(id: id, name: name)) as ResponseSavedProgram).value;

  Future<void> deleteProgram(String id) => ask(RequestDeleteProgram(id: id));

  // ---- The plan of the year ----

  static int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  Future<YearPlan> yearPlan() async =>
      (await ask(RequestYearPlan(offsetMinutes: _offset)) as ResponseYearPlan).value;

  /// What a change would do, or why it cannot be done.
  Future<(YearPreview?, YearProblem?)> previewYear(YearChange change) async =>
      switch (await ask(RequestPreviewYear(change: change, offsetMinutes: _offset))) {
        ResponseYearPreview(:final value) => (value, null),
        ResponseYearProblem(:final value) => (null, value),
        final other => throw StateError('$other'),
      };

  Future<(YearPlan?, YearProblem?)> changeYear(YearChange change) async =>
      switch (await ask(RequestChangeYear(change: change, offsetMinutes: _offset))) {
        ResponseYearPlan(:final value) => (value, null),
        ResponseYearProblem(:final value) => (null, value),
        final other => throw StateError('$other'),
      };

  // ---- Without a plan ----

  /// What to start with on each exercise: the sets of last time.
  Future<List<FreeSuggestion>> freeSuggestions(List<ExerciseName> exercises) async =>
      (await ask(RequestFreeSuggestions(exercises: exercises)) as ResponseFreeSuggestions).value;

  Future<WorkoutView> startFree(String id, List<FreeExercise> exercises) async =>
      (await ask(RequestStartFree(id: id, exercises: exercises)) as ResponseWorkout).value;

  // ---- Codes ----

  /// The code of a saved program; null when it is too large for one.
  Future<ProgramCode?> shareProgram(String id) async =>
      _code(await ask(RequestShareProgram(id: id)));

  /// The code of a program that is being changed; null when it cannot be shared as it is.
  Future<ProgramCode?> shareForm(ProgramForm form) async =>
      _code(await ask(RequestShareForm(form: form)));

  static ProgramCode? _code(Response response) =>
      response is ResponseProgramCode ? response.value : null;

  Future<QrCode> qrCode(String text) async =>
      (await ask(RequestQrCode(text: text)) as ResponseQrCode).value;

  /// The program in a code, or why it cannot be read.
  Future<(CodePreview?, CodeProblem?)> readCode(String code) async =>
      switch (await ask(RequestReadCode(code: code))) {
        ResponseCodePreview(:final value) => (value, null),
        ResponseCodeProblem(:final value) => (null, value),
        final other => throw StateError('$other'),
      };

  /// The saved program; null when the code cannot be read any more.
  Future<SavedProgram?> importCode(String code, {required String newId}) async =>
      switch (await ask(RequestImportCode(code: code, newId: newId))) {
        ResponseSavedProgram(:final value) => value,
        _ => null,
      };
}
