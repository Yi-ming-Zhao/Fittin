/// What only the body page asks the core.
library;

import '../../bridge/core.dart';

extension BodyCore on Core {
  static int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  /// [days] back from today are in the charts; null for all.
  Future<BodyView> body({int? days}) async =>
      (await ask(RequestBody(offsetMinutes: _offset, days: days)) as ResponseBody).value;

  /// The unit of the body page only: the gym keeps its own.
  Future<void> setBodyUnit(WeightUnit unit) => ask(RequestSetBodyUnit(unit: unit));

  /// The problems, or none when it was saved. [id] is made by the app.
  Future<List<MeasurementProblem>> saveMeasurement(String id, MeasurementForm form) async =>
      switch (await ask(RequestSaveMeasurement(id: id, form: form))) {
        ResponseMeasurementProblems(:final value) => value,
        _ => const [],
      };

  Future<MeasurementView> deleteMeasurement(String id, {bool deleted = true}) async =>
      (await ask(RequestDeleteMeasurement(id: id, deleted: deleted)) as ResponseMeasurement).value;

  Future<List<PhotoCard>> photos() async =>
      (await ask(const RequestPhotos()) as ResponsePhotos).value;

  Future<List<PhotoCard>> savePhoto(PhotoCard photo) async =>
      (await ask(RequestSavePhoto(photo: photo)) as ResponsePhotos).value;

  Future<List<PhotoCard>> deletePhoto(String id) async =>
      (await ask(RequestDeletePhoto(id: id)) as ResponsePhotos).value;
}

/// What only the private check-in asks. Its answers are the lifter's own: never in a log.
extension CheckInCore on Core {
  static int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  /// Without a [day], today.
  Future<CheckInView> checkIn([Date? day]) async =>
      (await ask(RequestCheckIn(day: day, offsetMinutes: _offset)) as ResponseCheckIn).value;

  /// What is there now, or what is wrong.
  Future<(CheckInView?, List<CheckInProblem>)> saveCheckIn(Date day, CheckInForm form) async =>
      _saved(await ask(RequestSaveCheckIn(day: day, form: form, offsetMinutes: _offset)));

  Future<String> privateEntry(Date day, PrivateKind kind) async =>
      (await ask(RequestPrivateEntry(day: day, kind: kind)) as ResponseText).value;

  /// [adult]: the lifter just said yes to a new entry.
  Future<(CheckInView?, List<CheckInProblem>)> savePrivateEntry(
    Date day,
    PrivateKind kind,
    String text, {
    required bool adult,
  }) async => _saved(
    await ask(
      RequestSavePrivateEntry(
        day: day,
        kind: kind,
        text: text,
        adult: adult,
        offsetMinutes: _offset,
      ),
    ),
  );

  Future<CheckInView> clearCheckIn(Date day) async =>
      (await ask(RequestClearCheckIn(day: day, offsetMinutes: _offset)) as ResponseCheckIn).value;

  static (CheckInView?, List<CheckInProblem>) _saved(Response response) => switch (response) {
    ResponseCheckInProblems(:final value) => (null, value),
    _ => ((response as ResponseCheckIn).value, const []),
  };
}
