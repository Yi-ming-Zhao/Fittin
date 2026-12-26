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
      case 36: return RequestSetLogging.load(deserializer);
      case 37: return RequestSetRestSignal.load(deserializer);
      case 38: return RequestSetPalette.load(deserializer);
      case 39: return RequestSetGlass.load(deserializer);
      case 40: return RequestCheckPalette.load(deserializer);
      case 41: return RequestSavePalette.load(deserializer);
      case 42: return RequestDeletePalette.load(deserializer);
      case 43: return RequestGyms.load(deserializer);
      case 44: return RequestSaveGym.load(deserializer);
      case 45: return RequestUseGym.load(deserializer);
      case 46: return RequestDeleteGym.load(deserializer);
      case 47: return RequestGymSample.load(deserializer);
      case 48: return RequestConvert.load(deserializer);
      case 49: return RequestExerciseUse.load(deserializer);
      case 50: return RequestData.load(deserializer);
      case 51: return RequestBackupContents.load(deserializer);
      case 52: return RequestExport.load(deserializer);
      case 53: return RequestDeleteEverything.load(deserializer);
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
class RequestSetLogging extends Request {
  const RequestSetLogging({
    required this.mode,
  }) : super();

  static RequestSetLogging load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetLogging(
      mode: LoggingMode.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final LoggingMode mode;

  RequestSetLogging copyWith({
    LoggingMode? mode,
  }) {
    return RequestSetLogging(
      mode: mode ?? this.mode,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(36);
    mode.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetLogging
      && mode == other.mode;
  }

  @override
  int get hashCode => mode.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'mode: $mode'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetLogging';
  }
}

@immutable
class RequestSetRestSignal extends Request {
  const RequestSetRestSignal({
    required this.sound,
    required this.vibration,
  }) : super();

  static RequestSetRestSignal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetRestSignal(
      sound: deserializer.deserializeBool(),
      vibration: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final bool sound;
  final bool vibration;

  RequestSetRestSignal copyWith({
    bool? sound,
    bool? vibration,
  }) {
    return RequestSetRestSignal(
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(37);
    serializer.serializeBool(sound);
    serializer.serializeBool(vibration);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetRestSignal
      && sound == other.sound
      && vibration == other.vibration;
  }

  @override
  int get hashCode => Object.hash(
        sound,
        vibration,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'sound: $sound, '
        'vibration: $vibration'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetRestSignal';
  }
}

@immutable
class RequestSetPalette extends Request {
  const RequestSetPalette({
    required this.id,
  }) : super();

  static RequestSetPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetPalette(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestSetPalette copyWith({
    String? id,
  }) {
    return RequestSetPalette(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(38);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetPalette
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

    return fullString ?? 'RequestSetPalette';
  }
}

@immutable
class RequestSetGlass extends Request {
  const RequestSetGlass({
    required this.opacity,
  }) : super();

  static RequestSetGlass load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetGlass(
      opacity: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double opacity;

  RequestSetGlass copyWith({
    double? opacity,
  }) {
    return RequestSetGlass(
      opacity: opacity ?? this.opacity,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(39);
    serializer.serializeFloat64(opacity);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetGlass
      && opacity == other.opacity;
  }

  @override
  int get hashCode => opacity.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'opacity: $opacity'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetGlass';
  }
}

@immutable
class RequestCheckPalette extends Request {
  const RequestCheckPalette({
    required this.palette,
  }) : super();

  static RequestCheckPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCheckPalette(
      palette: Palette.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Palette palette;

  RequestCheckPalette copyWith({
    Palette? palette,
  }) {
    return RequestCheckPalette(
      palette: palette ?? this.palette,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(40);
    palette.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCheckPalette
      && palette == other.palette;
  }

  @override
  int get hashCode => palette.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'palette: $palette'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCheckPalette';
  }
}

@immutable
class RequestSavePalette extends Request {
  const RequestSavePalette({
    required this.palette,
  }) : super();

  static RequestSavePalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSavePalette(
      palette: Palette.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Palette palette;

  RequestSavePalette copyWith({
    Palette? palette,
  }) {
    return RequestSavePalette(
      palette: palette ?? this.palette,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(41);
    palette.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSavePalette
      && palette == other.palette;
  }

  @override
  int get hashCode => palette.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'palette: $palette'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSavePalette';
  }
}

@immutable
class RequestDeletePalette extends Request {
  const RequestDeletePalette({
    required this.id,
  }) : super();

  static RequestDeletePalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeletePalette(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeletePalette copyWith({
    String? id,
  }) {
    return RequestDeletePalette(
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

    return other is RequestDeletePalette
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

    return fullString ?? 'RequestDeletePalette';
  }
}

@immutable
class RequestGyms extends Request {
  const RequestGyms(
  ) : super();

  static RequestGyms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestGyms(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(43);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestGyms;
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

    return fullString ?? 'RequestGyms';
  }
}

@immutable
class RequestSaveGym extends Request {
  const RequestSaveGym({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveGym(
      id: deserializer.deserializeString(),
      form: GymForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final GymForm form;

  RequestSaveGym copyWith({
    String? id,
    GymForm? form,
  }) {
    return RequestSaveGym(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(44);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveGym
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

    return fullString ?? 'RequestSaveGym';
  }
}

@immutable
class RequestUseGym extends Request {
  const RequestUseGym({
    required this.id,
  }) : super();

  static RequestUseGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestUseGym(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestUseGym copyWith({
    String? id,
  }) {
    return RequestUseGym(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(45);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestUseGym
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

    return fullString ?? 'RequestUseGym';
  }
}

@immutable
class RequestDeleteGym extends Request {
  const RequestDeleteGym({
    required this.id,
  }) : super();

  static RequestDeleteGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteGym(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteGym copyWith({
    String? id,
  }) {
    return RequestDeleteGym(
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

    return other is RequestDeleteGym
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

    return fullString ?? 'RequestDeleteGym';
  }
}

@immutable
class RequestGymSample extends Request {
  const RequestGymSample({
    required this.form,
    this.bar,
    required this.wanted,
    required this.pick,
  }) : super();

  static RequestGymSample load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestGymSample(
      form: GymForm.deserialize(deserializer),
      bar: TraitHelpers.deserializeOptionStr(deserializer),
      wanted: Weight.deserialize(deserializer),
      pick: Pick.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final GymForm form;
  final String? bar;
  final Weight wanted;
  final Pick pick;

  RequestGymSample copyWith({
    GymForm? form,
    String? Function()? bar,
    Weight? wanted,
    Pick? pick,
  }) {
    return RequestGymSample(
      form: form ?? this.form,
      bar: bar == null ? this.bar : bar(),
      wanted: wanted ?? this.wanted,
      pick: pick ?? this.pick,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(47);
    form.serialize(serializer);
    TraitHelpers.serializeOptionStr(bar, serializer);
    wanted.serialize(serializer);
    pick.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestGymSample
      && form == other.form
      && bar == other.bar
      && wanted == other.wanted
      && pick == other.pick;
  }

  @override
  int get hashCode => Object.hash(
        form,
        bar,
        wanted,
        pick,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form, '
        'bar: $bar, '
        'wanted: $wanted, '
        'pick: $pick'
        ')';
      return true;
    }());

    return fullString ?? 'RequestGymSample';
  }
}

@immutable
class RequestConvert extends Request {
  const RequestConvert({
    required this.weight,
    required this.to,
  }) : super();

  static RequestConvert load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestConvert(
      weight: Weight.deserialize(deserializer),
      to: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;
  final WeightUnit to;

  RequestConvert copyWith({
    Weight? weight,
    WeightUnit? to,
  }) {
    return RequestConvert(
      weight: weight ?? this.weight,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(48);
    weight.serialize(serializer);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestConvert
      && weight == other.weight
      && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weight: $weight, '
        'to: $to'
        ')';
      return true;
    }());

    return fullString ?? 'RequestConvert';
  }
}

@immutable
class RequestExerciseUse extends Request {
  const RequestExerciseUse({
    required this.id,
  }) : super();

  static RequestExerciseUse load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExerciseUse(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestExerciseUse copyWith({
    String? id,
  }) {
    return RequestExerciseUse(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(49);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExerciseUse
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

    return fullString ?? 'RequestExerciseUse';
  }
}

@immutable
class RequestData extends Request {
  const RequestData(
  ) : super();

  static RequestData load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestData(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(50);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestData;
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

    return fullString ?? 'RequestData';
  }
}

@immutable
class RequestBackupContents extends Request {
  const RequestBackupContents({
    required this.name,
  }) : super();

  static RequestBackupContents load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestBackupContents(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  RequestBackupContents copyWith({
    String? name,
  }) {
    return RequestBackupContents(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(51);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestBackupContents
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

    return fullString ?? 'RequestBackupContents';
  }
}

@immutable
class RequestExport extends Request {
  const RequestExport({
    required this.format,
    required this.offsetMinutes,
  }) : super();

  static RequestExport load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExport(
      format: ExportFormat.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExportFormat format;
  final int offsetMinutes;

  RequestExport copyWith({
    ExportFormat? format,
    int? offsetMinutes,
  }) {
    return RequestExport(
      format: format ?? this.format,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(52);
    format.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExport
      && format == other.format
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        format,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'format: $format, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExport';
  }
}

@immutable
class RequestDeleteEverything extends Request {
  const RequestDeleteEverything(
  ) : super();

  static RequestDeleteEverything load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteEverything(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(53);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteEverything;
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

    return fullString ?? 'RequestDeleteEverything';
  }
}
