// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Request {
  const Request();

  void serialize(BinarySerializer serializer);

  static Request deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return RequestAbout.load(deserializer);
      case 1: return RequestSettings.load(deserializer);
      case 2: return RequestSetUnit.load(deserializer);
      case 3: return RequestLoadBar.load(deserializer);
      case 4: return RequestSetLanguage.load(deserializer);
      case 5: return RequestHome.load(deserializer);
      case 6: return RequestPrograms.load(deserializer);
      case 7: return RequestSetup.load(deserializer);
      case 8: return RequestStartRun.load(deserializer);
      case 9: return RequestEndRun.load(deserializer);
      case 10: return RequestDay.load(deserializer);
      case 11: return RequestStartWorkout.load(deserializer);
      case 12: return RequestWorkout.load(deserializer);
      case 13: return RequestCommand.load(deserializer);
      case 14: return RequestPreview.load(deserializer);
      case 15: return RequestCommandKeeping.load(deserializer);
      case 16: return RequestHistory.load(deserializer);
      case 17: return RequestDiscarded.load(deserializer);
      case 18: return RequestDecide.load(deserializer);
      case 19: return RequestSetMax.load(deserializer);
      case 20: return RequestLoad.load(deserializer);
      case 21: return RequestExercises.load(deserializer);
      case 22: return RequestBackups.load(deserializer);
      case 23: return RequestMakeBackup.load(deserializer);
      case 24: return RequestRestoreBackup.load(deserializer);
      case 25: return RequestProgram.load(deserializer);
      case 26: return RequestMonths.load(deserializer);
      case 27: return RequestSetFormula.load(deserializer);
      case 28: return RequestSetDisplayName.load(deserializer);
      case 29: return RequestDemo.load(deserializer);
      case 30: return RequestStartPreview.load(deserializer);
      case 31: return RequestExercise.load(deserializer);
      case 32: return RequestSaveExercise.load(deserializer);
      case 33: return RequestDeleteExercise.load(deserializer);
      case 34: return RequestMilestones.load(deserializer);
      case 35: return RequestSetMilestones.load(deserializer);
      case 36: return RequestBody.load(deserializer);
      case 37: return RequestSetBodyUnit.load(deserializer);
      case 38: return RequestSaveMeasurement.load(deserializer);
      case 39: return RequestDeleteMeasurement.load(deserializer);
      case 40: return RequestPhotos.load(deserializer);
      case 41: return RequestSavePhoto.load(deserializer);
      case 42: return RequestDeletePhoto.load(deserializer);
      case 43: return RequestCardio.load(deserializer);
      case 44: return RequestCardioActivities.load(deserializer);
      case 45: return RequestSaveCardioActivity.load(deserializer);
      case 46: return RequestDeleteCardioActivity.load(deserializer);
      case 47: return RequestCardioRecords.load(deserializer);
      case 48: return RequestCardioRecord.load(deserializer);
      case 49: return RequestSaveCardioRecord.load(deserializer);
      case 50: return RequestDeleteCardioRecord.load(deserializer);
      case 51: return RequestStartRecording.load(deserializer);
      case 52: return RequestRecord.load(deserializer);
      case 53: return RequestRecording.load(deserializer);
      case 54: return RequestDiscardRecording.load(deserializer);
      case 55: return RequestSaveRecording.load(deserializer);
      case 56: return RequestRoute.load(deserializer);
      case 57: return RequestRouteMap.load(deserializer);
      case 58: return RequestExportRoute.load(deserializer);
      case 59: return RequestDeleteRoute.load(deserializer);
      case 60: return RequestRoutes.load(deserializer);
      case 61: return RequestImportFile.load(deserializer);
      case 62: return RequestImportColumns.load(deserializer);
      case 63: return RequestImportRecords.load(deserializer);
      default: throw Exception('Unknown variant index for Request: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Request bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Request.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class RequestAbout extends Request {
  const RequestAbout(
  ) : super();

  static RequestAbout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAbout(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAbout;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestAbout';
  }
}

@immutable
class RequestSettings extends Request {
  const RequestSettings(
  ) : super();

  static RequestSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSettings(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSettings;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestSettings';
  }
}

@immutable
class RequestSetUnit extends Request {
  const RequestSetUnit({
    required this.unit,
  }) : super();

  static RequestSetUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetUnit(
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WeightUnit unit;

  RequestSetUnit copyWith({
    WeightUnit? unit,
  }) {
    return RequestSetUnit(
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    unit.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetUnit
      && unit == other.unit;
  }

  @override
  int get hashCode => unit.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetUnit';
  }
}

@immutable
class RequestLoadBar extends Request {
  const RequestLoadBar({
    required this.wanted,
  }) : super();

  static RequestLoadBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLoadBar(
      wanted: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight wanted;

  RequestLoadBar copyWith({
    Weight? wanted,
  }) {
    return RequestLoadBar(
      wanted: wanted ?? this.wanted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    wanted.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLoadBar
      && wanted == other.wanted;
  }

  @override
  int get hashCode => wanted.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'wanted: $wanted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestLoadBar';
  }
}

@immutable
class RequestSetLanguage extends Request {
  const RequestSetLanguage({
    required this.language,
  }) : super();

  static RequestSetLanguage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetLanguage(
      language: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String language;

  RequestSetLanguage copyWith({
    String? language,
  }) {
    return RequestSetLanguage(
      language: language ?? this.language,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(language);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetLanguage
      && language == other.language;
  }

  @override
  int get hashCode => language.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'language: $language'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetLanguage';
  }
}

@immutable
class RequestHome extends Request {
  const RequestHome(
  ) : super();

  static RequestHome load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestHome(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestHome;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestHome';
  }
}

@immutable
class RequestPrograms extends Request {
  const RequestPrograms(
  ) : super();

  static RequestPrograms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPrograms(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPrograms;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestPrograms';
  }
}

@immutable
class RequestSetup extends Request {
  const RequestSetup({
    required this.program,
  }) : super();

  static RequestSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetup(
      program: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;

  RequestSetup copyWith({
    String? program,
  }) {
    return RequestSetup(
      program: program ?? this.program,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeString(program);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetup
      && program == other.program;
  }

  @override
  int get hashCode => program.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetup';
  }
}

@immutable
class RequestStartRun extends Request {
  const RequestStartRun({
    required this.id,
    required this.program,
    required this.maxes,
  }) : super();

  static RequestStartRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartRun(
      id: deserializer.deserializeString(),
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String program;
  final List<LiftMax> maxes;

  RequestStartRun copyWith({
    String? id,
    String? program,
    List<LiftMax>? maxes,
  }) {
    return RequestStartRun(
      id: id ?? this.id,
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeString(id);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartRun
      && id == other.id
      && program == other.program
      && listEquals(maxes, other.maxes);
  }

  @override
  int get hashCode => Object.hash(
        id,
        program,
        maxes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'program: $program, '
        'maxes: $maxes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartRun';
  }
}

@immutable
class RequestEndRun extends Request {
  const RequestEndRun({
    required this.run,
  }) : super();

  static RequestEndRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestEndRun(
      run: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String run;

  RequestEndRun copyWith({
    String? run,
  }) {
    return RequestEndRun(
      run: run ?? this.run,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.serializeString(run);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestEndRun
      && run == other.run;
  }

  @override
  int get hashCode => run.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'run: $run'
        ')';
      return true;
    }());

    return fullString ?? 'RequestEndRun';
  }
}

@immutable
class RequestDay extends Request {
  const RequestDay({
    required this.day,
  }) : super();

  static RequestDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDay(
      day: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int day;

  RequestDay copyWith({
    int? day,
  }) {
    return RequestDay(
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.serializeUint32(day);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDay
      && day == other.day;
  }

  @override
  int get hashCode => day.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDay';
  }
}

@immutable
class RequestStartWorkout extends Request {
  const RequestStartWorkout({
    required this.id,
    this.day,
  }) : super();

  static RequestStartWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartWorkout(
      id: deserializer.deserializeString(),
      day: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int? day;

  RequestStartWorkout copyWith({
    String? id,
    int? Function()? day,
  }) {
    return RequestStartWorkout(
      id: id ?? this.id,
      day: day == null ? this.day : day(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionU32(day, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartWorkout
      && id == other.id
      && day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        id,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartWorkout';
  }
}

@immutable
class RequestWorkout extends Request {
  const RequestWorkout({
    required this.id,
  }) : super();

  static RequestWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestWorkout(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestWorkout copyWith({
    String? id,
  }) {
    return RequestWorkout(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestWorkout
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestWorkout';
  }
}

@immutable
class RequestCommand extends Request {
  const RequestCommand({
    required this.workout,
    required this.id,
    required this.changes,
  }) : super();

  static RequestCommand load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCommand(
      workout: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
      changes: TraitHelpers.deserializeVectorChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String id;
  final List<Change> changes;

  RequestCommand copyWith({
    String? workout,
    String? id,
    List<Change>? changes,
  }) {
    return RequestCommand(
      workout: workout ?? this.workout,
      id: id ?? this.id,
      changes: changes ?? this.changes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.serializeString(workout);
    serializer.serializeString(id);
    TraitHelpers.serializeVectorChange(changes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCommand
      && workout == other.workout
      && id == other.id
      && listEquals(changes, other.changes);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        id,
        changes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'id: $id, '
        'changes: $changes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCommand';
  }
}

@immutable
class RequestPreview extends Request {
  const RequestPreview({
    required this.workout,
    required this.changes,
  }) : super();

  static RequestPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPreview(
      workout: deserializer.deserializeString(),
      changes: TraitHelpers.deserializeVectorChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final List<Change> changes;

  RequestPreview copyWith({
    String? workout,
    List<Change>? changes,
  }) {
    return RequestPreview(
      workout: workout ?? this.workout,
      changes: changes ?? this.changes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.serializeString(workout);
    TraitHelpers.serializeVectorChange(changes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPreview
      && workout == other.workout
      && listEquals(changes, other.changes);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        changes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'changes: $changes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPreview';
  }
}

@immutable
class RequestCommandKeeping extends Request {
  const RequestCommandKeeping({
    required this.workout,
    required this.id,
    required this.changes,
  }) : super();

  static RequestCommandKeeping load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCommandKeeping(
      workout: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
      changes: TraitHelpers.deserializeVectorChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String id;
  final List<Change> changes;

  RequestCommandKeeping copyWith({
    String? workout,
    String? id,
    List<Change>? changes,
  }) {
    return RequestCommandKeeping(
      workout: workout ?? this.workout,
      id: id ?? this.id,
      changes: changes ?? this.changes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    serializer.serializeString(workout);
    serializer.serializeString(id);
    TraitHelpers.serializeVectorChange(changes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCommandKeeping
      && workout == other.workout
      && id == other.id
      && listEquals(changes, other.changes);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        id,
        changes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'id: $id, '
        'changes: $changes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCommandKeeping';
  }
}

@immutable
class RequestHistory extends Request {
  const RequestHistory({
    this.before,
    required this.limit,
  }) : super();

  static RequestHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestHistory(
      before: TraitHelpers.deserializeOptionF64(deserializer),
      limit: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double? before;
  final int limit;

  RequestHistory copyWith({
    double? Function()? before,
    int? limit,
  }) {
    return RequestHistory(
      before: before == null ? this.before : before(),
      limit: limit ?? this.limit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    TraitHelpers.serializeOptionF64(before, serializer);
    serializer.serializeUint32(limit);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestHistory
      && before == other.before
      && limit == other.limit;
  }

  @override
  int get hashCode => Object.hash(
        before,
        limit,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'before: $before, '
        'limit: $limit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestHistory';
  }
}

@immutable
class RequestDiscarded extends Request {
  const RequestDiscarded(
  ) : super();

  static RequestDiscarded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDiscarded(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDiscarded;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestDiscarded';
  }
}

@immutable
class RequestDecide extends Request {
  const RequestDecide({
    required this.id,
    required this.proposal,
    required this.accept,
  }) : super();

  static RequestDecide load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDecide(
      id: deserializer.deserializeString(),
      proposal: deserializer.deserializeString(),
      accept: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String proposal;
  final bool accept;

  RequestDecide copyWith({
    String? id,
    String? proposal,
    bool? accept,
  }) {
    return RequestDecide(
      id: id ?? this.id,
      proposal: proposal ?? this.proposal,
      accept: accept ?? this.accept,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    serializer.serializeString(id);
    serializer.serializeString(proposal);
    serializer.serializeBool(accept);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDecide
      && id == other.id
      && proposal == other.proposal
      && accept == other.accept;
  }

  @override
  int get hashCode => Object.hash(
        id,
        proposal,
        accept,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'proposal: $proposal, '
        'accept: $accept'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDecide';
  }
}

@immutable
class RequestSetMax extends Request {
  const RequestSetMax({
    required this.id,
    required this.lift,
    required this.max,
  }) : super();

  static RequestSetMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetMax(
      id: deserializer.deserializeString(),
      lift: deserializer.deserializeString(),
      max: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String lift;
  final Weight max;

  RequestSetMax copyWith({
    String? id,
    String? lift,
    Weight? max,
  }) {
    return RequestSetMax(
      id: id ?? this.id,
      lift: lift ?? this.lift,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    serializer.serializeString(id);
    serializer.serializeString(lift);
    max.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetMax
      && id == other.id
      && lift == other.lift
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        id,
        lift,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'lift: $lift, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetMax';
  }
}

@immutable
class RequestLoad extends Request {
  const RequestLoad({
    required this.exercise,
    required this.wanted,
    required this.pick,
  }) : super();

  static RequestLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLoad(
      exercise: deserializer.deserializeString(),
      wanted: Weight.deserialize(deserializer),
      pick: Pick.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final Weight wanted;
  final Pick pick;

  RequestLoad copyWith({
    String? exercise,
    Weight? wanted,
    Pick? pick,
  }) {
    return RequestLoad(
      exercise: exercise ?? this.exercise,
      wanted: wanted ?? this.wanted,
      pick: pick ?? this.pick,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    serializer.serializeString(exercise);
    wanted.serialize(serializer);
    pick.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLoad
      && exercise == other.exercise
      && wanted == other.wanted
      && pick == other.pick;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        wanted,
        pick,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'wanted: $wanted, '
        'pick: $pick'
        ')';
      return true;
    }());

    return fullString ?? 'RequestLoad';
  }
}

@immutable
class RequestExercises extends Request {
  const RequestExercises({
    required this.query,
    this.equipment,
    this.muscle,
  }) : super();

  static RequestExercises load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExercises(
      query: deserializer.deserializeString(),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      muscle: TraitHelpers.deserializeOptionMuscle(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String query;
  final EquipmentKind? equipment;
  final Muscle? muscle;

  RequestExercises copyWith({
    String? query,
    EquipmentKind? Function()? equipment,
    Muscle? Function()? muscle,
  }) {
    return RequestExercises(
      query: query ?? this.query,
      equipment: equipment == null ? this.equipment : equipment(),
      muscle: muscle == null ? this.muscle : muscle(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    serializer.serializeString(query);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    TraitHelpers.serializeOptionMuscle(muscle, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExercises
      && query == other.query
      && equipment == other.equipment
      && muscle == other.muscle;
  }

  @override
  int get hashCode => Object.hash(
        query,
        equipment,
        muscle,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'query: $query, '
        'equipment: $equipment, '
        'muscle: $muscle'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExercises';
  }
}

@immutable
class RequestBackups extends Request {
  const RequestBackups(
  ) : super();

  static RequestBackups load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestBackups(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestBackups;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestBackups';
  }
}

@immutable
class RequestMakeBackup extends Request {
  const RequestMakeBackup(
  ) : super();

  static RequestMakeBackup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMakeBackup(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMakeBackup;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestMakeBackup';
  }
}

@immutable
class RequestRestoreBackup extends Request {
  const RequestRestoreBackup({
    required this.name,
  }) : super();

  static RequestRestoreBackup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRestoreBackup(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  RequestRestoreBackup copyWith({
    String? name,
  }) {
    return RequestRestoreBackup(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRestoreBackup
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRestoreBackup';
  }
}

@immutable
class RequestProgram extends Request {
  const RequestProgram({
    required this.id,
  }) : super();

  static RequestProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestProgram(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestProgram copyWith({
    String? id,
  }) {
    return RequestProgram(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(25);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestProgram
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestProgram';
  }
}

@immutable
class RequestMonths extends Request {
  const RequestMonths({
    required this.offsetMinutes,
  }) : super();

  static RequestMonths load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMonths(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestMonths copyWith({
    int? offsetMinutes,
  }) {
    return RequestMonths(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(26);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMonths
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestMonths';
  }
}

@immutable
class RequestSetFormula extends Request {
  const RequestSetFormula({
    required this.formula,
  }) : super();

  static RequestSetFormula load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetFormula(
      formula: Formula.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Formula formula;

  RequestSetFormula copyWith({
    Formula? formula,
  }) {
    return RequestSetFormula(
      formula: formula ?? this.formula,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(27);
    formula.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetFormula
      && formula == other.formula;
  }

  @override
  int get hashCode => formula.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'formula: $formula'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetFormula';
  }
}

@immutable
class RequestSetDisplayName extends Request {
  const RequestSetDisplayName({
    required this.name,
  }) : super();

  static RequestSetDisplayName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetDisplayName(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  RequestSetDisplayName copyWith({
    String? name,
  }) {
    return RequestSetDisplayName(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(28);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetDisplayName
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetDisplayName';
  }
}

@immutable
class RequestDemo extends Request {
  const RequestDemo({
    required this.now,
    required this.offsetMinutes,
  }) : super();

  static RequestDemo load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDemo(
      now: deserializer.deserializeFloat64(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double now;
  final int offsetMinutes;

  RequestDemo copyWith({
    double? now,
    int? offsetMinutes,
  }) {
    return RequestDemo(
      now: now ?? this.now,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(29);
    serializer.serializeFloat64(now);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDemo
      && now == other.now
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        now,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'now: $now, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDemo';
  }
}

@immutable
class RequestStartPreview extends Request {
  const RequestStartPreview({
    required this.program,
    required this.maxes,
  }) : super();

  static RequestStartPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartPreview(
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;
  final List<LiftMax> maxes;

  RequestStartPreview copyWith({
    String? program,
    List<LiftMax>? maxes,
  }) {
    return RequestStartPreview(
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(30);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartPreview
      && program == other.program
      && listEquals(maxes, other.maxes);
  }

  @override
  int get hashCode => Object.hash(
        program,
        maxes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'maxes: $maxes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartPreview';
  }
}

@immutable
class RequestExercise extends Request {
  const RequestExercise({
    required this.id,
  }) : super();

  static RequestExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExercise(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestExercise copyWith({
    String? id,
  }) {
    return RequestExercise(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(31);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExercise
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExercise';
  }
}

@immutable
class RequestSaveExercise extends Request {
  const RequestSaveExercise({
    required this.id,
    required this.form,
    this.copiedFrom,
  }) : super();

  static RequestSaveExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveExercise(
      id: deserializer.deserializeString(),
      form: ExerciseForm.deserialize(deserializer),
      copiedFrom: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final ExerciseForm form;
  final String? copiedFrom;

  RequestSaveExercise copyWith({
    String? id,
    ExerciseForm? form,
    String? Function()? copiedFrom,
  }) {
    return RequestSaveExercise(
      id: id ?? this.id,
      form: form ?? this.form,
      copiedFrom: copiedFrom == null ? this.copiedFrom : copiedFrom(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(32);
    serializer.serializeString(id);
    form.serialize(serializer);
    TraitHelpers.serializeOptionStr(copiedFrom, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveExercise
      && id == other.id
      && form == other.form
      && copiedFrom == other.copiedFrom;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
        copiedFrom,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form, '
        'copiedFrom: $copiedFrom'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveExercise';
  }
}

@immutable
class RequestDeleteExercise extends Request {
  const RequestDeleteExercise({
    required this.id,
  }) : super();

  static RequestDeleteExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteExercise(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteExercise copyWith({
    String? id,
  }) {
    return RequestDeleteExercise(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(33);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteExercise
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteExercise';
  }
}

@immutable
class RequestMilestones extends Request {
  const RequestMilestones(
  ) : super();

  static RequestMilestones load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMilestones(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(34);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMilestones;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestMilestones';
  }
}

@immutable
class RequestSetMilestones extends Request {
  const RequestSetMilestones({
    required this.exercises,
  }) : super();

  static RequestSetMilestones load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetMilestones(
      exercises: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<String> exercises;

  RequestSetMilestones copyWith({
    List<String>? exercises,
  }) {
    return RequestSetMilestones(
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(35);
    TraitHelpers.serializeVectorStr(exercises, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetMilestones
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => exercises.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetMilestones';
  }
}

@immutable
class RequestBody extends Request {
  const RequestBody({
    required this.offsetMinutes,
    this.days,
  }) : super();

  static RequestBody load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestBody(
      offsetMinutes: deserializer.deserializeInt32(),
      days: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;
  final int? days;

  RequestBody copyWith({
    int? offsetMinutes,
    int? Function()? days,
  }) {
    return RequestBody(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      days: days == null ? this.days : days(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(36);
    serializer.serializeInt32(offsetMinutes);
    TraitHelpers.serializeOptionU32(days, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestBody
      && offsetMinutes == other.offsetMinutes
      && days == other.days;
  }

  @override
  int get hashCode => Object.hash(
        offsetMinutes,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes, '
        'days: $days'
        ')';
      return true;
    }());

    return fullString ?? 'RequestBody';
  }
}

@immutable
class RequestSetBodyUnit extends Request {
  const RequestSetBodyUnit({
    required this.unit,
  }) : super();

  static RequestSetBodyUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetBodyUnit(
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WeightUnit unit;

  RequestSetBodyUnit copyWith({
    WeightUnit? unit,
  }) {
    return RequestSetBodyUnit(
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(37);
    unit.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetBodyUnit
      && unit == other.unit;
  }

  @override
  int get hashCode => unit.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetBodyUnit';
  }
}

@immutable
class RequestSaveMeasurement extends Request {
  const RequestSaveMeasurement({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveMeasurement(
      id: deserializer.deserializeString(),
      form: MeasurementForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final MeasurementForm form;

  RequestSaveMeasurement copyWith({
    String? id,
    MeasurementForm? form,
  }) {
    return RequestSaveMeasurement(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(38);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveMeasurement
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveMeasurement';
  }
}

@immutable
class RequestDeleteMeasurement extends Request {
  const RequestDeleteMeasurement({
    required this.id,
    required this.deleted,
  }) : super();

  static RequestDeleteMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteMeasurement(
      id: deserializer.deserializeString(),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool deleted;

  RequestDeleteMeasurement copyWith({
    String? id,
    bool? deleted,
  }) {
    return RequestDeleteMeasurement(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(39);
    serializer.serializeString(id);
    serializer.serializeBool(deleted);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteMeasurement
      && id == other.id
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteMeasurement';
  }
}

@immutable
class RequestPhotos extends Request {
  const RequestPhotos(
  ) : super();

  static RequestPhotos load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPhotos(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(40);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPhotos;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestPhotos';
  }
}

@immutable
class RequestSavePhoto extends Request {
  const RequestSavePhoto({
    required this.photo,
  }) : super();

  static RequestSavePhoto load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSavePhoto(
      photo: PhotoCard.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PhotoCard photo;

  RequestSavePhoto copyWith({
    PhotoCard? photo,
  }) {
    return RequestSavePhoto(
      photo: photo ?? this.photo,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(41);
    photo.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSavePhoto
      && photo == other.photo;
  }

  @override
  int get hashCode => photo.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'photo: $photo'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSavePhoto';
  }
}

@immutable
class RequestDeletePhoto extends Request {
  const RequestDeletePhoto({
    required this.id,
  }) : super();

  static RequestDeletePhoto load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeletePhoto(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeletePhoto copyWith({
    String? id,
  }) {
    return RequestDeletePhoto(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(42);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeletePhoto
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeletePhoto';
  }
}

@immutable
class RequestCardio extends Request {
  const RequestCardio({
    required this.offsetMinutes,
  }) : super();

  static RequestCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardio(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestCardio copyWith({
    int? offsetMinutes,
  }) {
    return RequestCardio(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(43);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardio
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardio';
  }
}

@immutable
class RequestCardioActivities extends Request {
  const RequestCardioActivities(
  ) : super();

  static RequestCardioActivities load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioActivities(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(44);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioActivities;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardioActivities';
  }
}

@immutable
class RequestSaveCardioActivity extends Request {
  const RequestSaveCardioActivity({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveCardioActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveCardioActivity(
      id: deserializer.deserializeString(),
      form: CardioActivityForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final CardioActivityForm form;

  RequestSaveCardioActivity copyWith({
    String? id,
    CardioActivityForm? form,
  }) {
    return RequestSaveCardioActivity(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(45);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveCardioActivity
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveCardioActivity';
  }
}

@immutable
class RequestDeleteCardioActivity extends Request {
  const RequestDeleteCardioActivity({
    required this.id,
    required this.deleted,
  }) : super();

  static RequestDeleteCardioActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteCardioActivity(
      id: deserializer.deserializeString(),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool deleted;

  RequestDeleteCardioActivity copyWith({
    String? id,
    bool? deleted,
  }) {
    return RequestDeleteCardioActivity(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(46);
    serializer.serializeString(id);
    serializer.serializeBool(deleted);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteCardioActivity
      && id == other.id
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteCardioActivity';
  }
}

@immutable
class RequestCardioRecords extends Request {
  const RequestCardioRecords({
    this.before,
    required this.limit,
  }) : super();

  static RequestCardioRecords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioRecords(
      before: TraitHelpers.deserializeOptionF64(deserializer),
      limit: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double? before;
  final int limit;

  RequestCardioRecords copyWith({
    double? Function()? before,
    int? limit,
  }) {
    return RequestCardioRecords(
      before: before == null ? this.before : before(),
      limit: limit ?? this.limit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(47);
    TraitHelpers.serializeOptionF64(before, serializer);
    serializer.serializeUint32(limit);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioRecords
      && before == other.before
      && limit == other.limit;
  }

  @override
  int get hashCode => Object.hash(
        before,
        limit,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'before: $before, '
        'limit: $limit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardioRecords';
  }
}

@immutable
class RequestCardioRecord extends Request {
  const RequestCardioRecord({
    required this.id,
  }) : super();

  static RequestCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioRecord(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestCardioRecord copyWith({
    String? id,
  }) {
    return RequestCardioRecord(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(48);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioRecord
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardioRecord';
  }
}

@immutable
class RequestSaveCardioRecord extends Request {
  const RequestSaveCardioRecord({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveCardioRecord(
      id: deserializer.deserializeString(),
      form: CardioForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final CardioForm form;

  RequestSaveCardioRecord copyWith({
    String? id,
    CardioForm? form,
  }) {
    return RequestSaveCardioRecord(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(49);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveCardioRecord
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveCardioRecord';
  }
}

@immutable
class RequestDeleteCardioRecord extends Request {
  const RequestDeleteCardioRecord({
    required this.id,
    required this.deleted,
  }) : super();

  static RequestDeleteCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteCardioRecord(
      id: deserializer.deserializeString(),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool deleted;

  RequestDeleteCardioRecord copyWith({
    String? id,
    bool? deleted,
  }) {
    return RequestDeleteCardioRecord(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(50);
    serializer.serializeString(id);
    serializer.serializeBool(deleted);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteCardioRecord
      && id == other.id
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteCardioRecord';
  }
}

@immutable
class RequestStartRecording extends Request {
  const RequestStartRecording({
    required this.id,
    required this.activity,
    required this.at,
    required this.ticks,
    required this.autoPause,
  }) : super();

  static RequestStartRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartRecording(
      id: deserializer.deserializeString(),
      activity: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      ticks: deserializer.deserializeFloat64(),
      autoPause: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String activity;
  final double at;
  final double ticks;
  final bool autoPause;

  RequestStartRecording copyWith({
    String? id,
    String? activity,
    double? at,
    double? ticks,
    bool? autoPause,
  }) {
    return RequestStartRecording(
      id: id ?? this.id,
      activity: activity ?? this.activity,
      at: at ?? this.at,
      ticks: ticks ?? this.ticks,
      autoPause: autoPause ?? this.autoPause,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(51);
    serializer.serializeString(id);
    serializer.serializeString(activity);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(ticks);
    serializer.serializeBool(autoPause);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartRecording
      && id == other.id
      && activity == other.activity
      && at == other.at
      && ticks == other.ticks
      && autoPause == other.autoPause;
  }

  @override
  int get hashCode => Object.hash(
        id,
        activity,
        at,
        ticks,
        autoPause,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'activity: $activity, '
        'at: $at, '
        'ticks: $ticks, '
        'autoPause: $autoPause'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartRecording';
  }
}

@immutable
class RequestRecord extends Request {
  const RequestRecord({
    required this.id,
    required this.at,
    required this.ticks,
    required this.events,
    required this.save,
  }) : super();

  static RequestRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRecord(
      id: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      ticks: deserializer.deserializeFloat64(),
      events: TraitHelpers.deserializeVectorRecordingEvent(deserializer),
      save: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final double at;
  final double ticks;
  final List<RecordingEvent> events;
  final bool save;

  RequestRecord copyWith({
    String? id,
    double? at,
    double? ticks,
    List<RecordingEvent>? events,
    bool? save,
  }) {
    return RequestRecord(
      id: id ?? this.id,
      at: at ?? this.at,
      ticks: ticks ?? this.ticks,
      events: events ?? this.events,
      save: save ?? this.save,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(52);
    serializer.serializeString(id);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(ticks);
    TraitHelpers.serializeVectorRecordingEvent(events, serializer);
    serializer.serializeBool(save);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRecord
      && id == other.id
      && at == other.at
      && ticks == other.ticks
      && listEquals(events, other.events)
      && save == other.save;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        ticks,
        events,
        save,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'ticks: $ticks, '
        'events: $events, '
        'save: $save'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRecord';
  }
}

@immutable
class RequestRecording extends Request {
  const RequestRecording({
    required this.id,
  }) : super();

  static RequestRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRecording(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestRecording copyWith({
    String? id,
  }) {
    return RequestRecording(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(53);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRecording
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRecording';
  }
}

@immutable
class RequestDiscardRecording extends Request {
  const RequestDiscardRecording({
    required this.id,
  }) : super();

  static RequestDiscardRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDiscardRecording(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDiscardRecording copyWith({
    String? id,
  }) {
    return RequestDiscardRecording(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(54);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDiscardRecording
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDiscardRecording';
  }
}

@immutable
class RequestSaveRecording extends Request {
  const RequestSaveRecording({
    required this.id,
    this.form,
  }) : super();

  static RequestSaveRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveRecording(
      id: deserializer.deserializeString(),
      form: TraitHelpers.deserializeOptionCardioForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final CardioForm? form;

  RequestSaveRecording copyWith({
    String? id,
    CardioForm? Function()? form,
  }) {
    return RequestSaveRecording(
      id: id ?? this.id,
      form: form == null ? this.form : form(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(55);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionCardioForm(form, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveRecording
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveRecording';
  }
}

@immutable
class RequestRoute extends Request {
  const RequestRoute({
    required this.id,
  }) : super();

  static RequestRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRoute(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestRoute copyWith({
    String? id,
  }) {
    return RequestRoute(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(56);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRoute
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRoute';
  }
}

@immutable
class RequestRouteMap extends Request {
  const RequestRouteMap({
    required this.id,
    this.zoom,
  }) : super();

  static RequestRouteMap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRouteMap(
      id: deserializer.deserializeString(),
      zoom: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int? zoom;

  RequestRouteMap copyWith({
    String? id,
    int? Function()? zoom,
  }) {
    return RequestRouteMap(
      id: id ?? this.id,
      zoom: zoom == null ? this.zoom : zoom(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(57);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionU32(zoom, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRouteMap
      && id == other.id
      && zoom == other.zoom;
  }

  @override
  int get hashCode => Object.hash(
        id,
        zoom,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'zoom: $zoom'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRouteMap';
  }
}

@immutable
class RequestExportRoute extends Request {
  const RequestExportRoute({
    required this.id,
  }) : super();

  static RequestExportRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExportRoute(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestExportRoute copyWith({
    String? id,
  }) {
    return RequestExportRoute(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(58);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExportRoute
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExportRoute';
  }
}

@immutable
class RequestDeleteRoute extends Request {
  const RequestDeleteRoute({
    required this.id,
  }) : super();

  static RequestDeleteRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteRoute(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteRoute copyWith({
    String? id,
  }) {
    return RequestDeleteRoute(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(59);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteRoute
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteRoute';
  }
}

@immutable
class RequestRoutes extends Request {
  const RequestRoutes(
  ) : super();

  static RequestRoutes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRoutes(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(60);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRoutes;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'RequestRoutes';
  }
}

@immutable
class RequestImportFile extends Request {
  const RequestImportFile({
    required this.id,
    required this.name,
    required this.part,
    required this.parts,
    required this.data,
    required this.offsetMinutes,
  }) : super();

  static RequestImportFile load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportFile(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      part: deserializer.deserializeUint32(),
      parts: deserializer.deserializeUint32(),
      data: deserializer.deserializeString(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String name;
  final int part;
  final int parts;
  final String data;
  final int offsetMinutes;

  RequestImportFile copyWith({
    String? id,
    String? name,
    int? part,
    int? parts,
    String? data,
    int? offsetMinutes,
  }) {
    return RequestImportFile(
      id: id ?? this.id,
      name: name ?? this.name,
      part: part ?? this.part,
      parts: parts ?? this.parts,
      data: data ?? this.data,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(61);
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeUint32(part);
    serializer.serializeUint32(parts);
    serializer.serializeString(data);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportFile
      && id == other.id
      && name == other.name
      && part == other.part
      && parts == other.parts
      && data == other.data
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        part,
        parts,
        data,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'part: $part, '
        'parts: $parts, '
        'data: $data, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportFile';
  }
}

@immutable
class RequestImportColumns extends Request {
  const RequestImportColumns({
    required this.file,
    required this.columns,
  }) : super();

  static RequestImportColumns load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportColumns(
      file: deserializer.deserializeString(),
      columns: ImportColumns.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String file;
  final ImportColumns columns;

  RequestImportColumns copyWith({
    String? file,
    ImportColumns? columns,
  }) {
    return RequestImportColumns(
      file: file ?? this.file,
      columns: columns ?? this.columns,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(62);
    serializer.serializeString(file);
    columns.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportColumns
      && file == other.file
      && columns == other.columns;
  }

  @override
  int get hashCode => Object.hash(
        file,
        columns,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'file: $file, '
        'columns: $columns'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportColumns';
  }
}

@immutable
class RequestImportRecords extends Request {
  const RequestImportRecords({
    required this.file,
    required this.records,
  }) : super();

  static RequestImportRecords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportRecords(
      file: deserializer.deserializeString(),
      records: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String file;
  final List<String> records;

  RequestImportRecords copyWith({
    String? file,
    List<String>? records,
  }) {
    return RequestImportRecords(
      file: file ?? this.file,
      records: records ?? this.records,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(63);
    serializer.serializeString(file);
    TraitHelpers.serializeVectorStr(records, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportRecords
      && file == other.file
      && listEquals(records, other.records);
  }

  @override
  int get hashCode => Object.hash(
        file,
        records,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'file: $file, '
        'records: $records'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportRecords';
  }
}
