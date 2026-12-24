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
