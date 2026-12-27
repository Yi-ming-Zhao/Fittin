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
