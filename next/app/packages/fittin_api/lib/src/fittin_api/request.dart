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
      case 36: return RequestProgramForm.load(deserializer);
      case 37: return RequestCheckProgram.load(deserializer);
      case 38: return RequestSaveProgram.load(deserializer);
      case 39: return RequestCopyProgram.load(deserializer);
      case 40: return RequestRenameProgram.load(deserializer);
      case 41: return RequestDeleteProgram.load(deserializer);
      case 42: return RequestSetsText.load(deserializer);
      case 43: return RequestReadSets.load(deserializer);
      case 44: return RequestDayText.load(deserializer);
      case 45: return RequestReadDay.load(deserializer);
      case 46: return RequestShareProgram.load(deserializer);
      case 47: return RequestShareForm.load(deserializer);
      case 48: return RequestReadCode.load(deserializer);
      case 49: return RequestImportCode.load(deserializer);
      case 50: return RequestStartReview.load(deserializer);
      case 51: return RequestFiveRepMax.load(deserializer);
      case 52: return RequestResumeRun.load(deserializer);
      case 53: return RequestSkipDay.load(deserializer);
      case 54: return RequestSetWorking.load(deserializer);
      case 55: return RequestReleaseWorkout.load(deserializer);
      case 56: return RequestPreviewRelease.load(deserializer);
      case 57: return RequestStartReleased.load(deserializer);
      case 58: return RequestSkipReleased.load(deserializer);
      case 59: return RequestFormView.load(deserializer);
      case 60: return RequestKeepDraft.load(deserializer);
      case 61: return RequestDraft.load(deserializer);
      case 62: return RequestDrafts.load(deserializer);
      case 63: return RequestDropDraft.load(deserializer);
      case 64: return RequestPattern.load(deserializer);
      case 65: return RequestApplyPattern.load(deserializer);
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
    required this.weights,
  }) : super();

  static RequestStartRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartRun(
      id: deserializer.deserializeString(),
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
      weights: TraitHelpers.deserializeVectorTrackWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String program;
  final List<LiftMax> maxes;
  final List<TrackWeight> weights;

  RequestStartRun copyWith({
    String? id,
    String? program,
    List<LiftMax>? maxes,
    List<TrackWeight>? weights,
  }) {
    return RequestStartRun(
      id: id ?? this.id,
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
      weights: weights ?? this.weights,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeString(id);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    TraitHelpers.serializeVectorTrackWeight(weights, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartRun
      && id == other.id
      && program == other.program
      && listEquals(maxes, other.maxes)
      && listEquals(weights, other.weights);
  }

  @override
  int get hashCode => Object.hash(
        id,
        program,
        maxes,
        weights,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'program: $program, '
        'maxes: $maxes, '
        'weights: $weights'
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
    required this.weights,
  }) : super();

  static RequestStartPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartPreview(
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
      weights: TraitHelpers.deserializeVectorTrackWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;
  final List<LiftMax> maxes;
  final List<TrackWeight> weights;

  RequestStartPreview copyWith({
    String? program,
    List<LiftMax>? maxes,
    List<TrackWeight>? weights,
  }) {
    return RequestStartPreview(
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
      weights: weights ?? this.weights,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(30);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    TraitHelpers.serializeVectorTrackWeight(weights, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartPreview
      && program == other.program
      && listEquals(maxes, other.maxes)
      && listEquals(weights, other.weights);
  }

  @override
  int get hashCode => Object.hash(
        program,
        maxes,
        weights,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'maxes: $maxes, '
        'weights: $weights'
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
class RequestProgramForm extends Request {
  const RequestProgramForm({
    this.id,
  }) : super();

  static RequestProgramForm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestProgramForm(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestProgramForm copyWith({
    String? Function()? id,
  }) {
    return RequestProgramForm(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(36);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestProgramForm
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

    return fullString ?? 'RequestProgramForm';
  }
}

@immutable
class RequestCheckProgram extends Request {
  const RequestCheckProgram({
    required this.form,
  }) : super();

  static RequestCheckProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCheckProgram(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestCheckProgram copyWith({
    ProgramForm? form,
  }) {
    return RequestCheckProgram(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(37);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCheckProgram
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCheckProgram';
  }
}

@immutable
class RequestSaveProgram extends Request {
  const RequestSaveProgram({
    required this.form,
    required this.newId,
    required this.asCopy,
  }) : super();

  static RequestSaveProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveProgram(
      form: ProgramForm.deserialize(deserializer),
      newId: deserializer.deserializeString(),
      asCopy: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;
  final String newId;
  final bool asCopy;

  RequestSaveProgram copyWith({
    ProgramForm? form,
    String? newId,
    bool? asCopy,
  }) {
    return RequestSaveProgram(
      form: form ?? this.form,
      newId: newId ?? this.newId,
      asCopy: asCopy ?? this.asCopy,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(38);
    form.serialize(serializer);
    serializer.serializeString(newId);
    serializer.serializeBool(asCopy);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveProgram
      && form == other.form
      && newId == other.newId
      && asCopy == other.asCopy;
  }

  @override
  int get hashCode => Object.hash(
        form,
        newId,
        asCopy,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form, '
        'newId: $newId, '
        'asCopy: $asCopy'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveProgram';
  }
}

@immutable
class RequestCopyProgram extends Request {
  const RequestCopyProgram({
    required this.id,
    required this.newId,
  }) : super();

  static RequestCopyProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCopyProgram(
      id: deserializer.deserializeString(),
      newId: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String newId;

  RequestCopyProgram copyWith({
    String? id,
    String? newId,
  }) {
    return RequestCopyProgram(
      id: id ?? this.id,
      newId: newId ?? this.newId,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(39);
    serializer.serializeString(id);
    serializer.serializeString(newId);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCopyProgram
      && id == other.id
      && newId == other.newId;
  }

  @override
  int get hashCode => Object.hash(
        id,
        newId,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'newId: $newId'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCopyProgram';
  }
}

@immutable
class RequestRenameProgram extends Request {
  const RequestRenameProgram({
    required this.id,
    required this.name,
  }) : super();

  static RequestRenameProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRenameProgram(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String name;

  RequestRenameProgram copyWith({
    String? id,
    String? name,
  }) {
    return RequestRenameProgram(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(40);
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRenameProgram
      && id == other.id
      && name == other.name;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRenameProgram';
  }
}

@immutable
class RequestDeleteProgram extends Request {
  const RequestDeleteProgram({
    required this.id,
  }) : super();

  static RequestDeleteProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteProgram(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteProgram copyWith({
    String? id,
  }) {
    return RequestDeleteProgram(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(41);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteProgram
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

    return fullString ?? 'RequestDeleteProgram';
  }
}

@immutable
class RequestSetsText extends Request {
  const RequestSetsText({
    required this.groups,
  }) : super();

  static RequestSetsText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetsText(
      groups: TraitHelpers.deserializeVectorGroupForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<GroupForm> groups;

  RequestSetsText copyWith({
    List<GroupForm>? groups,
  }) {
    return RequestSetsText(
      groups: groups ?? this.groups,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(42);
    TraitHelpers.serializeVectorGroupForm(groups, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetsText
      && listEquals(groups, other.groups);
  }

  @override
  int get hashCode => groups.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'groups: $groups'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetsText';
  }
}

@immutable
class RequestReadSets extends Request {
  const RequestReadSets({
    required this.text,
  }) : super();

  static RequestReadSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadSets(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  RequestReadSets copyWith({
    String? text,
  }) {
    return RequestReadSets(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(43);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadSets
      && text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadSets';
  }
}

@immutable
class RequestDayText extends Request {
  const RequestDayText({
    required this.day,
  }) : super();

  static RequestDayText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDayText(
      day: DayForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final DayForm day;

  RequestDayText copyWith({
    DayForm? day,
  }) {
    return RequestDayText(
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(44);
    day.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDayText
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

    return fullString ?? 'RequestDayText';
  }
}

@immutable
class RequestReadDay extends Request {
  const RequestReadDay({
    required this.text,
    required this.day,
  }) : super();

  static RequestReadDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadDay(
      text: deserializer.deserializeString(),
      day: DayForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;
  final DayForm day;

  RequestReadDay copyWith({
    String? text,
    DayForm? day,
  }) {
    return RequestReadDay(
      text: text ?? this.text,
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(45);
    serializer.serializeString(text);
    day.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadDay
      && text == other.text
      && day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        text,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text, '
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadDay';
  }
}

@immutable
class RequestShareProgram extends Request {
  const RequestShareProgram({
    required this.id,
  }) : super();

  static RequestShareProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestShareProgram(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestShareProgram copyWith({
    String? id,
  }) {
    return RequestShareProgram(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(46);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestShareProgram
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

    return fullString ?? 'RequestShareProgram';
  }
}

@immutable
class RequestShareForm extends Request {
  const RequestShareForm({
    required this.form,
  }) : super();

  static RequestShareForm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestShareForm(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestShareForm copyWith({
    ProgramForm? form,
  }) {
    return RequestShareForm(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(47);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestShareForm
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestShareForm';
  }
}

@immutable
class RequestReadCode extends Request {
  const RequestReadCode({
    required this.code,
  }) : super();

  static RequestReadCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadCode(
      code: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String code;

  RequestReadCode copyWith({
    String? code,
  }) {
    return RequestReadCode(
      code: code ?? this.code,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(48);
    serializer.serializeString(code);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadCode
      && code == other.code;
  }

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'code: $code'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadCode';
  }
}

@immutable
class RequestImportCode extends Request {
  const RequestImportCode({
    required this.code,
    required this.newId,
  }) : super();

  static RequestImportCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportCode(
      code: deserializer.deserializeString(),
      newId: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String code;
  final String newId;

  RequestImportCode copyWith({
    String? code,
    String? newId,
  }) {
    return RequestImportCode(
      code: code ?? this.code,
      newId: newId ?? this.newId,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(49);
    serializer.serializeString(code);
    serializer.serializeString(newId);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportCode
      && code == other.code
      && newId == other.newId;
  }

  @override
  int get hashCode => Object.hash(
        code,
        newId,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'code: $code, '
        'newId: $newId'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportCode';
  }
}

@immutable
class RequestStartReview extends Request {
  const RequestStartReview({
    required this.program,
    required this.maxes,
    required this.weights,
  }) : super();

  static RequestStartReview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartReview(
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
      weights: TraitHelpers.deserializeVectorTrackWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;
  final List<LiftMax> maxes;
  final List<TrackWeight> weights;

  RequestStartReview copyWith({
    String? program,
    List<LiftMax>? maxes,
    List<TrackWeight>? weights,
  }) {
    return RequestStartReview(
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
      weights: weights ?? this.weights,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(50);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    TraitHelpers.serializeVectorTrackWeight(weights, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartReview
      && program == other.program
      && listEquals(maxes, other.maxes)
      && listEquals(weights, other.weights);
  }

  @override
  int get hashCode => Object.hash(
        program,
        maxes,
        weights,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'maxes: $maxes, '
        'weights: $weights'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartReview';
  }
}

@immutable
class RequestFiveRepMax extends Request {
  const RequestFiveRepMax({
    required this.oneRepMax,
  }) : super();

  static RequestFiveRepMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFiveRepMax(
      oneRepMax: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight oneRepMax;

  RequestFiveRepMax copyWith({
    Weight? oneRepMax,
  }) {
    return RequestFiveRepMax(
      oneRepMax: oneRepMax ?? this.oneRepMax,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(51);
    oneRepMax.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFiveRepMax
      && oneRepMax == other.oneRepMax;
  }

  @override
  int get hashCode => oneRepMax.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'oneRepMax: $oneRepMax'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFiveRepMax';
  }
}

@immutable
class RequestResumeRun extends Request {
  const RequestResumeRun({
    required this.run,
  }) : super();

  static RequestResumeRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestResumeRun(
      run: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String run;

  RequestResumeRun copyWith({
    String? run,
  }) {
    return RequestResumeRun(
      run: run ?? this.run,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(52);
    serializer.serializeString(run);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestResumeRun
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

    return fullString ?? 'RequestResumeRun';
  }
}

@immutable
class RequestSkipDay extends Request {
  const RequestSkipDay({
    required this.id,
    required this.day,
  }) : super();

  static RequestSkipDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSkipDay(
      id: deserializer.deserializeString(),
      day: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int day;

  RequestSkipDay copyWith({
    String? id,
    int? day,
  }) {
    return RequestSkipDay(
      id: id ?? this.id,
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(53);
    serializer.serializeString(id);
    serializer.serializeUint32(day);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSkipDay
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

    return fullString ?? 'RequestSkipDay';
  }
}

@immutable
class RequestSetWorking extends Request {
  const RequestSetWorking({
    required this.id,
    required this.track,
    required this.weight,
  }) : super();

  static RequestSetWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetWorking(
      id: deserializer.deserializeString(),
      track: deserializer.deserializeString(),
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String track;
  final Weight weight;

  RequestSetWorking copyWith({
    String? id,
    String? track,
    Weight? weight,
  }) {
    return RequestSetWorking(
      id: id ?? this.id,
      track: track ?? this.track,
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(54);
    serializer.serializeString(id);
    serializer.serializeString(track);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetWorking
      && id == other.id
      && track == other.track
      && weight == other.weight;
  }

  @override
  int get hashCode => Object.hash(
        id,
        track,
        weight,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'track: $track, '
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetWorking';
  }
}

@immutable
class RequestReleaseWorkout extends Request {
  const RequestReleaseWorkout({
    required this.workout,
    required this.id,
  }) : super();

  static RequestReleaseWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReleaseWorkout(
      workout: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String id;

  RequestReleaseWorkout copyWith({
    String? workout,
    String? id,
  }) {
    return RequestReleaseWorkout(
      workout: workout ?? this.workout,
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(55);
    serializer.serializeString(workout);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReleaseWorkout
      && workout == other.workout
      && id == other.id;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        id,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReleaseWorkout';
  }
}

@immutable
class RequestPreviewRelease extends Request {
  const RequestPreviewRelease({
    required this.workout,
  }) : super();

  static RequestPreviewRelease load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPreviewRelease(
      workout: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;

  RequestPreviewRelease copyWith({
    String? workout,
  }) {
    return RequestPreviewRelease(
      workout: workout ?? this.workout,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(56);
    serializer.serializeString(workout);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPreviewRelease
      && workout == other.workout;
  }

  @override
  int get hashCode => workout.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPreviewRelease';
  }
}

@immutable
class RequestStartReleased extends Request {
  const RequestStartReleased({
    required this.id,
    required this.at,
  }) : super();

  static RequestStartReleased load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartReleased(
      id: deserializer.deserializeString(),
      at: DayPlace.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final DayPlace at;

  RequestStartReleased copyWith({
    String? id,
    DayPlace? at,
  }) {
    return RequestStartReleased(
      id: id ?? this.id,
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(57);
    serializer.serializeString(id);
    at.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartReleased
      && id == other.id
      && at == other.at;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartReleased';
  }
}

@immutable
class RequestSkipReleased extends Request {
  const RequestSkipReleased({
    required this.id,
    required this.at,
  }) : super();

  static RequestSkipReleased load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSkipReleased(
      id: deserializer.deserializeString(),
      at: DayPlace.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final DayPlace at;

  RequestSkipReleased copyWith({
    String? id,
    DayPlace? at,
  }) {
    return RequestSkipReleased(
      id: id ?? this.id,
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(58);
    serializer.serializeString(id);
    at.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSkipReleased
      && id == other.id
      && at == other.at;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSkipReleased';
  }
}

@immutable
class RequestFormView extends Request {
  const RequestFormView({
    required this.form,
  }) : super();

  static RequestFormView load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFormView(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestFormView copyWith({
    ProgramForm? form,
  }) {
    return RequestFormView(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(59);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFormView
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFormView';
  }
}

@immutable
class RequestKeepDraft extends Request {
  const RequestKeepDraft({
    required this.form,
  }) : super();

  static RequestKeepDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestKeepDraft(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestKeepDraft copyWith({
    ProgramForm? form,
  }) {
    return RequestKeepDraft(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(60);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestKeepDraft
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestKeepDraft';
  }
}

@immutable
class RequestDraft extends Request {
  const RequestDraft({
    this.id,
  }) : super();

  static RequestDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDraft(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestDraft copyWith({
    String? Function()? id,
  }) {
    return RequestDraft(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(61);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDraft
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

    return fullString ?? 'RequestDraft';
  }
}

@immutable
class RequestDrafts extends Request {
  const RequestDrafts(
  ) : super();

  static RequestDrafts load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDrafts(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(62);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDrafts;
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

    return fullString ?? 'RequestDrafts';
  }
}

@immutable
class RequestDropDraft extends Request {
  const RequestDropDraft({
    this.id,
  }) : super();

  static RequestDropDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDropDraft(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestDropDraft copyWith({
    String? Function()? id,
  }) {
    return RequestDropDraft(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(63);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDropDraft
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

    return fullString ?? 'RequestDropDraft';
  }
}

@immutable
class RequestPattern extends Request {
  const RequestPattern({
    required this.slot,
    this.track,
  }) : super();

  static RequestPattern load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPattern(
      slot: SlotForm.deserialize(deserializer),
      track: TraitHelpers.deserializeOptionTrackForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final SlotForm slot;
  final TrackForm? track;

  RequestPattern copyWith({
    SlotForm? slot,
    TrackForm? Function()? track,
  }) {
    return RequestPattern(
      slot: slot ?? this.slot,
      track: track == null ? this.track : track(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(64);
    slot.serialize(serializer);
    TraitHelpers.serializeOptionTrackForm(track, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPattern
      && slot == other.slot
      && track == other.track;
  }

  @override
  int get hashCode => Object.hash(
        slot,
        track,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'slot: $slot, '
        'track: $track'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPattern';
  }
}

@immutable
class RequestApplyPattern extends Request {
  const RequestApplyPattern({
    required this.slot,
    this.track,
    required this.pattern,
    required this.newTrack,
  }) : super();

  static RequestApplyPattern load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestApplyPattern(
      slot: SlotForm.deserialize(deserializer),
      track: TraitHelpers.deserializeOptionTrackForm(deserializer),
      pattern: PatternForm.deserialize(deserializer),
      newTrack: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final SlotForm slot;
  final TrackForm? track;
  final PatternForm pattern;
  final String newTrack;

  RequestApplyPattern copyWith({
    SlotForm? slot,
    TrackForm? Function()? track,
    PatternForm? pattern,
    String? newTrack,
  }) {
    return RequestApplyPattern(
      slot: slot ?? this.slot,
      track: track == null ? this.track : track(),
      pattern: pattern ?? this.pattern,
      newTrack: newTrack ?? this.newTrack,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(65);
    slot.serialize(serializer);
    TraitHelpers.serializeOptionTrackForm(track, serializer);
    pattern.serialize(serializer);
    serializer.serializeString(newTrack);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestApplyPattern
      && slot == other.slot
      && track == other.track
      && pattern == other.pattern
      && newTrack == other.newTrack;
  }

  @override
  int get hashCode => Object.hash(
        slot,
        track,
        pattern,
        newTrack,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'slot: $slot, '
        'track: $track, '
        'pattern: $pattern, '
        'newTrack: $newTrack'
        ')';
      return true;
    }());

    return fullString ?? 'RequestApplyPattern';
  }
}
