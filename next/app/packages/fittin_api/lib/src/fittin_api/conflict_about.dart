// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ConflictAbout {
  const ConflictAbout();

  void serialize(BinarySerializer serializer);

  static ConflictAbout deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ConflictAboutSet.load(deserializer);
      case 1: return ConflictAboutNote.load(deserializer);
      case 2: return ConflictAboutActiveProgram.load(deserializer);
      case 3: return ConflictAboutProgram.load(deserializer);
      case 4: return ConflictAboutExercise.load(deserializer);
      case 5: return ConflictAboutGym.load(deserializer);
      case 6: return ConflictAboutPalette.load(deserializer);
      case 7: return ConflictAboutMeasurement.load(deserializer);
      case 8: return ConflictAboutCardio.load(deserializer);
      case 9: return ConflictAboutActivity.load(deserializer);
      default: throw Exception('Unknown variant index for ConflictAbout: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ConflictAbout bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ConflictAbout.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ConflictAboutSet extends ConflictAbout {
  const ConflictAboutSet({
    required this.workout,
    required this.exercise,
    required this.number,
    required this.warmUp,
  }) : super();

  static ConflictAboutSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutSet(
      workout: ConflictWorkout.deserialize(deserializer),
      exercise: deserializer.deserializeString(),
      number: deserializer.deserializeUint32(),
      warmUp: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ConflictWorkout workout;
  final String exercise;
  final int number;
  final bool warmUp;

  ConflictAboutSet copyWith({
    ConflictWorkout? workout,
    String? exercise,
    int? number,
    bool? warmUp,
  }) {
    return ConflictAboutSet(
      workout: workout ?? this.workout,
      exercise: exercise ?? this.exercise,
      number: number ?? this.number,
      warmUp: warmUp ?? this.warmUp,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    workout.serialize(serializer);
    serializer.serializeString(exercise);
    serializer.serializeUint32(number);
    serializer.serializeBool(warmUp);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutSet
      && workout == other.workout
      && exercise == other.exercise
      && number == other.number
      && warmUp == other.warmUp;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        exercise,
        number,
        warmUp,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'exercise: $exercise, '
        'number: $number, '
        'warmUp: $warmUp'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictAboutSet';
  }
}

@immutable
class ConflictAboutNote extends ConflictAbout {
  const ConflictAboutNote({
    required this.workout,
    this.exercise,
  }) : super();

  static ConflictAboutNote load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutNote(
      workout: ConflictWorkout.deserialize(deserializer),
      exercise: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ConflictWorkout workout;
  final String? exercise;

  ConflictAboutNote copyWith({
    ConflictWorkout? workout,
    String? Function()? exercise,
  }) {
    return ConflictAboutNote(
      workout: workout ?? this.workout,
      exercise: exercise == null ? this.exercise : exercise(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    workout.serialize(serializer);
    TraitHelpers.serializeOptionStr(exercise, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutNote
      && workout == other.workout
      && exercise == other.exercise;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        exercise,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'exercise: $exercise'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictAboutNote';
  }
}

@immutable
class ConflictAboutActiveProgram extends ConflictAbout {
  const ConflictAboutActiveProgram(
  ) : super();

  static ConflictAboutActiveProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutActiveProgram(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutActiveProgram;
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

    return fullString ?? 'ConflictAboutActiveProgram';
  }
}

@immutable
class ConflictAboutProgram extends ConflictAbout {
  const ConflictAboutProgram({
    required this.name,
  }) : super();

  static ConflictAboutProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutProgram(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictAboutProgram copyWith({
    String? name,
  }) {
    return ConflictAboutProgram(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutProgram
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

    return fullString ?? 'ConflictAboutProgram';
  }
}

@immutable
class ConflictAboutExercise extends ConflictAbout {
  const ConflictAboutExercise({
    required this.name,
  }) : super();

  static ConflictAboutExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutExercise(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictAboutExercise copyWith({
    String? name,
  }) {
    return ConflictAboutExercise(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutExercise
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

    return fullString ?? 'ConflictAboutExercise';
  }
}

@immutable
class ConflictAboutGym extends ConflictAbout {
  const ConflictAboutGym({
    required this.name,
  }) : super();

  static ConflictAboutGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutGym(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictAboutGym copyWith({
    String? name,
  }) {
    return ConflictAboutGym(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutGym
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

    return fullString ?? 'ConflictAboutGym';
  }
}

@immutable
class ConflictAboutPalette extends ConflictAbout {
  const ConflictAboutPalette({
    required this.name,
  }) : super();

  static ConflictAboutPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutPalette(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictAboutPalette copyWith({
    String? name,
  }) {
    return ConflictAboutPalette(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutPalette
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

    return fullString ?? 'ConflictAboutPalette';
  }
}

@immutable
class ConflictAboutMeasurement extends ConflictAbout {
  const ConflictAboutMeasurement({
    required this.at,
  }) : super();

  static ConflictAboutMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutMeasurement(
      at: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double at;

  ConflictAboutMeasurement copyWith({
    double? at,
  }) {
    return ConflictAboutMeasurement(
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeFloat64(at);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutMeasurement
      && at == other.at;
  }

  @override
  int get hashCode => at.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictAboutMeasurement';
  }
}

@immutable
class ConflictAboutCardio extends ConflictAbout {
  const ConflictAboutCardio({
    required this.name,
    required this.at,
  }) : super();

  static ConflictAboutCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutCardio(
      name: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final double at;

  ConflictAboutCardio copyWith({
    String? name,
    double? at,
  }) {
    return ConflictAboutCardio(
      name: name ?? this.name,
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeString(name);
    serializer.serializeFloat64(at);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutCardio
      && name == other.name
      && at == other.at;
  }

  @override
  int get hashCode => Object.hash(
        name,
        at,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictAboutCardio';
  }
}

@immutable
class ConflictAboutActivity extends ConflictAbout {
  const ConflictAboutActivity({
    required this.name,
  }) : super();

  static ConflictAboutActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictAboutActivity(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictAboutActivity copyWith({
    String? name,
  }) {
    return ConflictAboutActivity(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictAboutActivity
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

    return fullString ?? 'ConflictAboutActivity';
  }
}
