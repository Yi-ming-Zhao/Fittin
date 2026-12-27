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
