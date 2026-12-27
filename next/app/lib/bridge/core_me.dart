/// What the tab Me asks the core: settings, palettes, gyms, the exercise library, all data.
library;

import 'core.dart';

/// The core refused what the lifter entered, and says why. Nothing was saved.
class GymRefused implements Exception {
  const GymRefused(this.problems);
  final List<GymProblem> problems;
}

class ExerciseRefused implements Exception {
  const ExerciseRefused(this.problems);
  final List<ExerciseProblem> problems;
}

class PaletteRefused implements Exception {
  const PaletteRefused(this.checks);
  final List<PaletteCheck> checks;
}

/// A file that cannot be read back in. Nothing has changed.
class FileRefused implements Exception {
  const FileRefused(this.problem);
  final FileProblem problem;
}

extension CoreMe on Core {
  Future<T> _as<T extends Response>(Request request) async {
    final response = await ask(request);
    if (response is T) return response;
    throw StateError('${request.runtimeType} was answered with ${response.runtimeType}');
  }

  Future<Settings> _settings(Request request) async => (await _as<ResponseSettings>(request)).value;

  Future<Settings> setDisplayName(String name) => _settings(RequestSetDisplayName(name: name));

  Future<Settings> setFormula(Formula formula) => _settings(RequestSetFormula(formula: formula));

  Future<Settings> setLogging(LoggingMode mode) => _settings(RequestSetLogging(mode: mode));

  Future<Settings> setRestSignal({required bool sound, required bool vibration}) =>
      _settings(RequestSetRestSignal(sound: sound, vibration: vibration));

  Future<Settings> setPalette(String id) => _settings(RequestSetPalette(id: id));

  Future<Settings> setGlass(double opacity) => _settings(RequestSetGlass(opacity: opacity));

  /// The rules of a readable palette, looked at while it is edited.
  Future<List<PaletteCheck>> checkPalette(Palette palette) async =>
      (await _as<ResponsePaletteChecks>(RequestCheckPalette(palette: palette))).value;

  /// Throws [PaletteRefused] when a check does not pass.
  Future<Settings> savePalette(Palette palette) async {
    final response = await ask(RequestSavePalette(palette: palette));
    if (response is ResponsePaletteChecks) throw PaletteRefused(response.value);
    return (response as ResponseSettings).value;
  }

  Future<Settings> deletePalette(String id) => _settings(RequestDeletePalette(id: id));

  /// The gyms, the one in use first.
  Future<List<GymView>> gyms() async => (await _as<ResponseGyms>(const RequestGyms())).value;

  /// Throws [GymRefused] when something is wrong with it.
  Future<List<GymView>> saveGym(String id, GymForm form) async {
    final response = await ask(RequestSaveGym(id: id, form: form));
    if (response is ResponseGymProblems) throw GymRefused(response.value);
    return (response as ResponseGyms).value;
  }

  Future<List<GymView>> useGym(String id) async =>
      (await _as<ResponseGyms>(RequestUseGym(id: id))).value;

  Future<List<GymView>> deleteGym(String id) async =>
      (await _as<ResponseGyms>(RequestDeleteGym(id: id))).value;

  /// What a gym makes of [wanted] on [bar], or on its main bar.
  Future<GymSample> gymSample(
    GymForm form, {
    String? bar,
    required Weight wanted,
    Pick pick = const PickNearest(),
  }) async {
    final request = RequestGymSample(form: form, bar: bar, wanted: wanted, pick: pick);
    final response = await ask(request);
    if (response is ResponseGymProblems) throw GymRefused(response.value);
    return (response as ResponseGymSample).value;
  }

  Future<Converted> convert(Weight weight, WeightUnit to) async =>
      (await _as<ResponseConverted>(RequestConvert(weight: weight, to: to))).value;

  Future<ExerciseView> exercise(String id) async =>
      (await _as<ResponseExercise>(RequestExercise(id: id))).value;

  /// Whether [exercise] gets warm-ups where the program has none, from the next workout on.
  Future<ExerciseView> setWarmUps(String exercise, {required bool on}) async =>
      (await _as<ResponseExercise>(RequestSetWarmUps(exercise: exercise, on: on))).value;

  /// Throws [ExerciseRefused] when something is wrong with it.
  Future<ExerciseView> saveExercise(String id, ExerciseForm form, {String? copiedFrom}) async {
    final response = await ask(RequestSaveExercise(id: id, form: form, copiedFrom: copiedFrom));
    if (response is ResponseExerciseProblems) throw ExerciseRefused(response.value);
    return (response as ResponseExercise).value;
  }

  Future<ExerciseView> deleteExercise(String id) async =>
      (await _as<ResponseExercise>(RequestDeleteExercise(id: id))).value;

  /// The last time it was done and the programs that have it.
  Future<ExerciseUse> exerciseUse(String id) async =>
      (await _as<ResponseExerciseUse>(RequestExerciseUse(id: id))).value;

  Future<Milestones> milestones() async =>
      (await _as<ResponseMilestones>(const RequestMilestones())).value;

  /// None: back to the lifts of the program, or the big three.
  Future<Milestones> setMilestones(List<String> exercises) async =>
      (await _as<ResponseMilestones>(RequestSetMilestones(exercises: exercises))).value;

  Future<DataView> data() async => (await _as<ResponseData>(const RequestData())).value;

  Future<BackupContents> backupContents(String name) async =>
      (await _as<ResponseBackupContents>(RequestBackupContents(name: name))).value;

  Future<ExportFile> export(ExportFormat format) async {
    final file = (await _as<ResponseExport>(
      RequestExport(format: format, offsetMinutes: DateTime.now().timeZoneOffset.inMinutes),
    )).value;
    if (format is! ExportFormatCsv) return file;
    // Without this mark at the start, a spreadsheet reads Chinese as noise. Dart drops it
    // from every text it reads, so the core cannot send it.
    return file.copyWith(text: '\u{feff}${file.text}');
  }

  /// What is in a file with everything. Throws [FileRefused] when it is not one.
  Future<FileContents> fileContents(String text) async {
    final response = await ask(RequestFileContents(text: text));
    if (response is ResponseFileProblem) throw FileRefused(response.value);
    return (response as ResponseFileContents).value;
  }

  /// Takes the data of such a file over. Throws [FileRefused] when it cannot.
  Future<Home> takeFile(String text, TakeHow how) async {
    final response = await ask(RequestTakeFile(text: text, how: how));
    if (response is ResponseFileProblem) throw FileRefused(response.value);
    return (response as ResponseHome).value;
  }

  /// What an import of old workouts from these tables would do. Nothing is saved.
  Future<HistoryPreview> previewHistory(List<HistoryTable> tables) async =>
      (await _as<ResponseHistoryPreview>(
        RequestPreviewHistory(tables: tables, offsetMinutes: _offset),
      )).value;

  /// Imports the new workouts, all or none, and says what was done.
  Future<HistoryPreview> importHistory(List<HistoryTable> tables) async =>
      (await _as<ResponseHistoryPreview>(
        RequestImportHistory(tables: tables, offsetMinutes: _offset),
      )).value;

  int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  Future<Home> deleteEverything() async =>
      (await _as<ResponseHome>(const RequestDeleteEverything())).value;
}
