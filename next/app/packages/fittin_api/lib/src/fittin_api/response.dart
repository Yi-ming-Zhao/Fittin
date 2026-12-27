// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Response {
  const Response();

  void serialize(BinarySerializer serializer);

  static Response deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ResponseAbout.load(deserializer);
      case 1: return ResponseSettings.load(deserializer);
      case 2: return ResponseBarLoad.load(deserializer);
      case 3: return ResponseFailed.load(deserializer);
      case 4: return ResponseHome.load(deserializer);
      case 5: return ResponsePrograms.load(deserializer);
      case 6: return ResponseSetup.load(deserializer);
      case 7: return ResponseDay.load(deserializer);
      case 8: return ResponseWorkout.load(deserializer);
      case 9: return ResponseHistory.load(deserializer);
      case 10: return ResponseLoaded.load(deserializer);
      case 11: return ResponseExercises.load(deserializer);
      case 12: return ResponseBackups.load(deserializer);
      case 13: return ResponsePreview.load(deserializer);
      case 14: return ResponseProgram.load(deserializer);
      case 15: return ResponseMonths.load(deserializer);
      case 16: return ResponseStartPreview.load(deserializer);
      case 17: return ResponseExercise.load(deserializer);
      case 18: return ResponseExerciseProblems.load(deserializer);
      case 19: return ResponseMilestones.load(deserializer);
      case 20: return ResponseBody.load(deserializer);
      case 21: return ResponseMeasurement.load(deserializer);
      case 22: return ResponseMeasurementProblems.load(deserializer);
      case 23: return ResponsePhotos.load(deserializer);
      case 24: return ResponseCardio.load(deserializer);
      case 25: return ResponseCardioActivities.load(deserializer);
      case 26: return ResponseCardioActivity.load(deserializer);
      case 27: return ResponseCardioActivityProblems.load(deserializer);
      case 28: return ResponseCardioRecords.load(deserializer);
      case 29: return ResponseCardioRecord.load(deserializer);
      case 30: return ResponseCardioProblems.load(deserializer);
      case 31: return ResponseRecording.load(deserializer);
      case 32: return ResponseRoute.load(deserializer);
      case 33: return ResponseRouteMap.load(deserializer);
      case 34: return ResponseRouteFile.load(deserializer);
      case 35: return ResponseRoutes.load(deserializer);
      case 36: return ResponseImportPart.load(deserializer);
      case 37: return ResponseImport.load(deserializer);
      case 38: return ResponseImportProblem.load(deserializer);
      case 39: return ResponseImported.load(deserializer);
      default: throw Exception('Unknown variant index for Response: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Response bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Response.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ResponseAbout extends Response {
  const ResponseAbout({
    required this.value,
  }) : super();

  static ResponseAbout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAbout(
      value: About.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final About value;

  ResponseAbout copyWith({
    About? value,
  }) {
    return ResponseAbout(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAbout
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAbout';
  }
}

@immutable
class ResponseSettings extends Response {
  const ResponseSettings({
    required this.value,
  }) : super();

  static ResponseSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSettings(
      value: Settings.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Settings value;

  ResponseSettings copyWith({
    Settings? value,
  }) {
    return ResponseSettings(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSettings
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSettings';
  }
}

@immutable
class ResponseBarLoad extends Response {
  const ResponseBarLoad({
    required this.value,
  }) : super();

  static ResponseBarLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBarLoad(
      value: BarLoad.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final BarLoad value;

  ResponseBarLoad copyWith({
    BarLoad? value,
  }) {
    return ResponseBarLoad(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBarLoad
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBarLoad';
  }
}

@immutable
class ResponseFailed extends Response {
  const ResponseFailed({
    required this.value,
  }) : super();

  static ResponseFailed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFailed(
      value: Failure.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Failure value;

  ResponseFailed copyWith({
    Failure? value,
  }) {
    return ResponseFailed(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFailed
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFailed';
  }
}

@immutable
class ResponseHome extends Response {
  const ResponseHome({
    required this.value,
  }) : super();

  static ResponseHome load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseHome(
      value: Home.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Home value;

  ResponseHome copyWith({
    Home? value,
  }) {
    return ResponseHome(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseHome
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseHome';
  }
}

@immutable
class ResponsePrograms extends Response {
  const ResponsePrograms({
    required this.value,
  }) : super();

  static ResponsePrograms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePrograms(
      value: TraitHelpers.deserializeVectorProgramCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ProgramCard> value;

  ResponsePrograms copyWith({
    List<ProgramCard>? value,
  }) {
    return ResponsePrograms(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    TraitHelpers.serializeVectorProgramCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePrograms
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePrograms';
  }
}

@immutable
class ResponseSetup extends Response {
  const ResponseSetup({
    required this.value,
  }) : super();

  static ResponseSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSetup(
      value: Setup.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Setup value;

  ResponseSetup copyWith({
    Setup? value,
  }) {
    return ResponseSetup(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSetup
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSetup';
  }
}

@immutable
class ResponseDay extends Response {
  const ResponseDay({
    required this.value,
  }) : super();

  static ResponseDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseDay(
      value: PlannedDay.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PlannedDay value;

  ResponseDay copyWith({
    PlannedDay? value,
  }) {
    return ResponseDay(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseDay
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseDay';
  }
}

@immutable
class ResponseWorkout extends Response {
  const ResponseWorkout({
    required this.value,
  }) : super();

  static ResponseWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseWorkout(
      value: WorkoutView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WorkoutView value;

  ResponseWorkout copyWith({
    WorkoutView? value,
  }) {
    return ResponseWorkout(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseWorkout
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseWorkout';
  }
}

@immutable
class ResponseHistory extends Response {
  const ResponseHistory({
    required this.value,
  }) : super();

  static ResponseHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseHistory(
      value: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<WorkoutCard> value;

  ResponseHistory copyWith({
    List<WorkoutCard>? value,
  }) {
    return ResponseHistory(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    TraitHelpers.serializeVectorWorkoutCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseHistory
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseHistory';
  }
}

@immutable
class ResponseLoaded extends Response {
  const ResponseLoaded({
    required this.value,
  }) : super();

  static ResponseLoaded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseLoaded(
      value: Loaded.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Loaded value;

  ResponseLoaded copyWith({
    Loaded? value,
  }) {
    return ResponseLoaded(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseLoaded
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseLoaded';
  }
}

@immutable
class ResponseExercises extends Response {
  const ResponseExercises({
    required this.value,
  }) : super();

  static ResponseExercises load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExercises(
      value: TraitHelpers.deserializeVectorExerciseCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ExerciseCard> value;

  ResponseExercises copyWith({
    List<ExerciseCard>? value,
  }) {
    return ResponseExercises(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    TraitHelpers.serializeVectorExerciseCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExercises
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExercises';
  }
}

@immutable
class ResponseBackups extends Response {
  const ResponseBackups({
    required this.value,
  }) : super();

  static ResponseBackups load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBackups(
      value: TraitHelpers.deserializeVectorBackupCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<BackupCard> value;

  ResponseBackups copyWith({
    List<BackupCard>? value,
  }) {
    return ResponseBackups(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    TraitHelpers.serializeVectorBackupCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBackups
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBackups';
  }
}

@immutable
class ResponsePreview extends Response {
  const ResponsePreview({
    required this.value,
  }) : super();

  static ResponsePreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePreview(
      value: TraitHelpers.deserializeVectorDifference(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<Difference> value;

  ResponsePreview copyWith({
    List<Difference>? value,
  }) {
    return ResponsePreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    TraitHelpers.serializeVectorDifference(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePreview
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePreview';
  }
}

@immutable
class ResponseProgram extends Response {
  const ResponseProgram({
    required this.value,
  }) : super();

  static ResponseProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseProgram(
      value: ProgramView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramView value;

  ResponseProgram copyWith({
    ProgramView? value,
  }) {
    return ResponseProgram(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseProgram
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseProgram';
  }
}

@immutable
class ResponseMonths extends Response {
  const ResponseMonths({
    required this.value,
  }) : super();

  static ResponseMonths load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMonths(
      value: TraitHelpers.deserializeVectorMonthView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<MonthView> value;

  ResponseMonths copyWith({
    List<MonthView>? value,
  }) {
    return ResponseMonths(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    TraitHelpers.serializeVectorMonthView(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMonths
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMonths';
  }
}

@immutable
class ResponseStartPreview extends Response {
  const ResponseStartPreview({
    required this.value,
  }) : super();

  static ResponseStartPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseStartPreview(
      value: TraitHelpers.deserializeVectorPlannedDay(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<PlannedDay> value;

  ResponseStartPreview copyWith({
    List<PlannedDay>? value,
  }) {
    return ResponseStartPreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    TraitHelpers.serializeVectorPlannedDay(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseStartPreview
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseStartPreview';
  }
}

@immutable
class ResponseExercise extends Response {
  const ResponseExercise({
    required this.value,
  }) : super();

  static ResponseExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExercise(
      value: ExerciseView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExerciseView value;

  ResponseExercise copyWith({
    ExerciseView? value,
  }) {
    return ResponseExercise(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExercise
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExercise';
  }
}

@immutable
class ResponseExerciseProblems extends Response {
  const ResponseExerciseProblems({
    required this.value,
  }) : super();

  static ResponseExerciseProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExerciseProblems(
      value: TraitHelpers.deserializeVectorExerciseProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ExerciseProblem> value;

  ResponseExerciseProblems copyWith({
    List<ExerciseProblem>? value,
  }) {
    return ResponseExerciseProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    TraitHelpers.serializeVectorExerciseProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExerciseProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExerciseProblems';
  }
}

@immutable
class ResponseMilestones extends Response {
  const ResponseMilestones({
    required this.value,
  }) : super();

  static ResponseMilestones load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMilestones(
      value: Milestones.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Milestones value;

  ResponseMilestones copyWith({
    Milestones? value,
  }) {
    return ResponseMilestones(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMilestones
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMilestones';
  }
}

@immutable
class ResponseBody extends Response {
  const ResponseBody({
    required this.value,
  }) : super();

  static ResponseBody load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBody(
      value: BodyView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final BodyView value;

  ResponseBody copyWith({
    BodyView? value,
  }) {
    return ResponseBody(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBody
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBody';
  }
}

@immutable
class ResponseMeasurement extends Response {
  const ResponseMeasurement({
    required this.value,
  }) : super();

  static ResponseMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMeasurement(
      value: MeasurementView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final MeasurementView value;

  ResponseMeasurement copyWith({
    MeasurementView? value,
  }) {
    return ResponseMeasurement(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMeasurement
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMeasurement';
  }
}

@immutable
class ResponseMeasurementProblems extends Response {
  const ResponseMeasurementProblems({
    required this.value,
  }) : super();

  static ResponseMeasurementProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMeasurementProblems(
      value: TraitHelpers.deserializeVectorMeasurementProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<MeasurementProblem> value;

  ResponseMeasurementProblems copyWith({
    List<MeasurementProblem>? value,
  }) {
    return ResponseMeasurementProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    TraitHelpers.serializeVectorMeasurementProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMeasurementProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMeasurementProblems';
  }
}

@immutable
class ResponsePhotos extends Response {
  const ResponsePhotos({
    required this.value,
  }) : super();

  static ResponsePhotos load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePhotos(
      value: TraitHelpers.deserializeVectorPhotoCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<PhotoCard> value;

  ResponsePhotos copyWith({
    List<PhotoCard>? value,
  }) {
    return ResponsePhotos(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    TraitHelpers.serializeVectorPhotoCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePhotos
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePhotos';
  }
}

@immutable
class ResponseCardio extends Response {
  const ResponseCardio({
    required this.value,
  }) : super();

  static ResponseCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardio(
      value: CardioHub.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioHub value;

  ResponseCardio copyWith({
    CardioHub? value,
  }) {
    return ResponseCardio(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardio
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardio';
  }
}

@immutable
class ResponseCardioActivities extends Response {
  const ResponseCardioActivities({
    required this.value,
  }) : super();

  static ResponseCardioActivities load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioActivities(
      value: TraitHelpers.deserializeVectorCardioActivityView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioActivityView> value;

  ResponseCardioActivities copyWith({
    List<CardioActivityView>? value,
  }) {
    return ResponseCardioActivities(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(25);
    TraitHelpers.serializeVectorCardioActivityView(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioActivities
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioActivities';
  }
}

@immutable
class ResponseCardioActivity extends Response {
  const ResponseCardioActivity({
    required this.value,
  }) : super();

  static ResponseCardioActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioActivity(
      value: CardioActivityView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioActivityView value;

  ResponseCardioActivity copyWith({
    CardioActivityView? value,
  }) {
    return ResponseCardioActivity(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(26);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioActivity
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioActivity';
  }
}

@immutable
class ResponseCardioActivityProblems extends Response {
  const ResponseCardioActivityProblems({
    required this.value,
  }) : super();

  static ResponseCardioActivityProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioActivityProblems(
      value: TraitHelpers.deserializeVectorCardioActivityProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioActivityProblem> value;

  ResponseCardioActivityProblems copyWith({
    List<CardioActivityProblem>? value,
  }) {
    return ResponseCardioActivityProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(27);
    TraitHelpers.serializeVectorCardioActivityProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioActivityProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioActivityProblems';
  }
}

@immutable
class ResponseCardioRecords extends Response {
  const ResponseCardioRecords({
    required this.value,
  }) : super();

  static ResponseCardioRecords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioRecords(
      value: TraitHelpers.deserializeVectorCardioCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioCard> value;

  ResponseCardioRecords copyWith({
    List<CardioCard>? value,
  }) {
    return ResponseCardioRecords(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(28);
    TraitHelpers.serializeVectorCardioCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioRecords
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioRecords';
  }
}

@immutable
class ResponseCardioRecord extends Response {
  const ResponseCardioRecord({
    required this.value,
  }) : super();

  static ResponseCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioRecord(
      value: CardioRecordView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioRecordView value;

  ResponseCardioRecord copyWith({
    CardioRecordView? value,
  }) {
    return ResponseCardioRecord(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(29);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioRecord
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioRecord';
  }
}

@immutable
class ResponseCardioProblems extends Response {
  const ResponseCardioProblems({
    required this.value,
  }) : super();

  static ResponseCardioProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioProblems(
      value: TraitHelpers.deserializeVectorCardioProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioProblem> value;

  ResponseCardioProblems copyWith({
    List<CardioProblem>? value,
  }) {
    return ResponseCardioProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(30);
    TraitHelpers.serializeVectorCardioProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioProblems';
  }
}

@immutable
class ResponseRecording extends Response {
  const ResponseRecording({
    required this.value,
  }) : super();

  static ResponseRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRecording(
      value: RecordingView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RecordingView value;

  ResponseRecording copyWith({
    RecordingView? value,
  }) {
    return ResponseRecording(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(31);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRecording
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRecording';
  }
}

@immutable
class ResponseRoute extends Response {
  const ResponseRoute({
    required this.value,
  }) : super();

  static ResponseRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRoute(
      value: RouteView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteView value;

  ResponseRoute copyWith({
    RouteView? value,
  }) {
    return ResponseRoute(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(32);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRoute
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRoute';
  }
}

@immutable
class ResponseRouteMap extends Response {
  const ResponseRouteMap({
    required this.value,
  }) : super();

  static ResponseRouteMap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRouteMap(
      value: RouteMapView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteMapView value;

  ResponseRouteMap copyWith({
    RouteMapView? value,
  }) {
    return ResponseRouteMap(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(33);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRouteMap
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRouteMap';
  }
}

@immutable
class ResponseRouteFile extends Response {
  const ResponseRouteFile({
    required this.value,
  }) : super();

  static ResponseRouteFile load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRouteFile(
      value: RouteFile.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteFile value;

  ResponseRouteFile copyWith({
    RouteFile? value,
  }) {
    return ResponseRouteFile(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(34);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRouteFile
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRouteFile';
  }
}

@immutable
class ResponseRoutes extends Response {
  const ResponseRoutes({
    required this.value,
  }) : super();

  static ResponseRoutes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRoutes(
      value: TraitHelpers.deserializeVectorRouteCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<RouteCard> value;

  ResponseRoutes copyWith({
    List<RouteCard>? value,
  }) {
    return ResponseRoutes(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(35);
    TraitHelpers.serializeVectorRouteCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRoutes
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRoutes';
  }
}

@immutable
class ResponseImportPart extends Response {
  const ResponseImportPart({
    required this.part,
  }) : super();

  static ResponseImportPart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImportPart(
      part: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int part;

  ResponseImportPart copyWith({
    int? part,
  }) {
    return ResponseImportPart(
      part: part ?? this.part,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(36);
    serializer.serializeUint32(part);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImportPart
      && part == other.part;
  }

  @override
  int get hashCode => part.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'part: $part'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImportPart';
  }
}

@immutable
class ResponseImport extends Response {
  const ResponseImport({
    required this.value,
  }) : super();

  static ResponseImport load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImport(
      value: ImportView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ImportView value;

  ResponseImport copyWith({
    ImportView? value,
  }) {
    return ResponseImport(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(37);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImport
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImport';
  }
}

@immutable
class ResponseImportProblem extends Response {
  const ResponseImportProblem({
    required this.value,
  }) : super();

  static ResponseImportProblem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImportProblem(
      value: ImportProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ImportProblem value;

  ResponseImportProblem copyWith({
    ImportProblem? value,
  }) {
    return ResponseImportProblem(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(38);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImportProblem
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImportProblem';
  }
}

@immutable
class ResponseImported extends Response {
  const ResponseImported({
    required this.records,
  }) : super();

  static ResponseImported load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImported(
      records: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int records;

  ResponseImported copyWith({
    int? records,
  }) {
    return ResponseImported(
      records: records ?? this.records,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(39);
    serializer.serializeUint32(records);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImported
      && records == other.records;
  }

  @override
  int get hashCode => records.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'records: $records'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImported';
  }
}
