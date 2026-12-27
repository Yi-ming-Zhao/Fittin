/// What only cardio asks the core.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../bridge/core.dart';

/// A record that was saved, or what is wrong with it.
typedef SavedRecord = ({CardioRecordView? record, List<CardioProblem> problems});

extension CardioCore on Core {
  static int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  Future<CardioHub> cardio() async =>
      (await ask(RequestCardio(offsetMinutes: _offset)) as ResponseCardio).value;

  Future<List<CardioActivityView>> cardioActivities() async =>
      (await ask(const RequestCardioActivities()) as ResponseCardioActivities).value;

  /// The problems, or none when it was saved.
  Future<List<CardioActivityProblem>> saveCardioActivity(
    String id,
    CardioActivityForm form,
  ) async => switch (await ask(RequestSaveCardioActivity(id: id, form: form))) {
    ResponseCardioActivityProblems(:final value) => value,
    _ => const [],
  };

  Future<void> deleteCardioActivity(String id, {bool deleted = true}) =>
      ask(RequestDeleteCardioActivity(id: id, deleted: deleted));

  Future<List<CardioCard>> cardioRecords({double? before, int limit = 30}) async => (await ask(
    RequestCardioRecords(before: before, limit: limit),
  ) as ResponseCardioRecords).value;

  Future<CardioRecordView> cardioRecord(String id) async =>
      (await ask(RequestCardioRecord(id: id)) as ResponseCardioRecord).value;

  Future<SavedRecord> saveCardioRecord(String id, CardioForm form) async =>
      _saved(await ask(RequestSaveCardioRecord(id: id, form: form)));

  Future<CardioRecordView> deleteCardioRecord(String id, {bool deleted = true}) async => (await ask(
    RequestDeleteCardioRecord(id: id, deleted: deleted),
  ) as ResponseCardioRecord).value;

  // ---- Recording ----

  Future<RecordingView> startRecording({
    required String id,
    required String activity,
    required double at,
    required double ticks,
    required bool autoPause,
  }) async => (await ask(
    RequestStartRecording(id: id, activity: activity, at: at, ticks: ticks, autoPause: autoPause),
  ) as ResponseRecording).value;

  Future<RecordingView> record({
    required String id,
    required double at,
    required double ticks,
    List<RecordingEvent> events = const [],
    bool save = false,
  }) async => (await ask(
    RequestRecord(id: id, at: at, ticks: ticks, events: events, save: save),
  ) as ResponseRecording).value;

  Future<RecordingView> recording(String id) async =>
      (await ask(RequestRecording(id: id)) as ResponseRecording).value;

  Future<void> discardRecording(String id) => ask(RequestDiscardRecording(id: id));

  Future<SavedRecord> saveRecording(String id, {CardioForm? form}) async =>
      _saved(await ask(RequestSaveRecording(id: id, form: form)));

  static SavedRecord _saved(Response response) => switch (response) {
    ResponseCardioProblems(:final value) => (record: null, problems: value),
    _ => (record: (response as ResponseCardioRecord).value, problems: const []),
  };

  // ---- Routes ----

  Future<RouteView> route(String id) async =>
      (await ask(RequestRoute(id: id)) as ResponseRoute).value;

  Future<RouteMapView> routeMap(String id, {int? zoom}) async =>
      (await ask(RequestRouteMap(id: id, zoom: zoom)) as ResponseRouteMap).value;

  Future<RouteFile> exportRoute(String id) async =>
      (await ask(RequestExportRoute(id: id)) as ResponseRouteFile).value;

  Future<CardioRecordView> deleteRoute(String id) async =>
      (await ask(RequestDeleteRoute(id: id)) as ResponseCardioRecord).value;

  Future<List<RouteCard>> routes() async =>
      (await ask(const RequestRoutes()) as ResponseRoutes).value;

  // ---- Import ----

  /// A message to the core holds at most 16 MB, so a file goes in parts.
  static const _part = 4 * 1024 * 1024;

  /// Sends a file; the answer to its last part is [ResponseImport] or
  /// [ResponseImportProblem].
  Future<Response> importFile(String id, String name, Uint8List bytes) async {
    final parts = math.max(1, (bytes.length / _part).ceil());
    late Response answer;
    for (var part = 0; part < parts; part++) {
      final end = math.min((part + 1) * _part, bytes.length);
      answer = await ask(
        RequestImportFile(
          id: id,
          name: name,
          part: part,
          parts: parts,
          data: base64Encode(Uint8List.sublistView(bytes, part * _part, end)),
          offsetMinutes: _offset,
        ),
      );
      if (answer is! ResponseImportPart) break;
    }
    return answer;
  }

  Future<Response> importColumns(String file, ImportColumns columns) =>
      ask(RequestImportColumns(file: file, columns: columns));

  Future<int> importRecords(String file, List<String> records) async =>
      (await ask(RequestImportRecords(file: file, records: records)) as ResponseImported).records;
}
