// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ChangeLabel {
  const ChangeLabel();

  void serialize(BinarySerializer serializer);

  static ChangeLabel deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ChangeLabelWorkingWeight.load(deserializer);
      case 1: return ChangeLabelMax.load(deserializer);
      case 2: return ChangeLabelDay.load(deserializer);
      case 3: return ChangeLabelSet.load(deserializer);
      case 4: return ChangeLabelExercise.load(deserializer);
      case 5: return ChangeLabelDate.load(deserializer);
      case 6: return ChangeLabelWorkout.load(deserializer);
      case 7: return ChangeLabelNote.load(deserializer);
      case 8: return ChangeLabelPreference.load(deserializer);
      case 9: return ChangeLabelProgramName.load(deserializer);
      case 10: return ChangeLabelPlanDay.load(deserializer);
      case 11: return ChangeLabelPlanSlot.load(deserializer);
      case 12: return ChangeLabelName.load(deserializer);
      case 13: return ChangeLabelNameZh.load(deserializer);
      case 14: return ChangeLabelEquipment.load(deserializer);
      case 15: return ChangeLabelMuscles.load(deserializer);
      case 16: return ChangeLabelMoreMuscles.load(deserializer);
      case 17: return ChangeLabelBrightness.load(deserializer);
      case 18: return ChangeLabelColor.load(deserializer);
      case 19: return ChangeLabelBodyWeight.load(deserializer);
      case 20: return ChangeLabelBodyFat.load(deserializer);
      case 21: return ChangeLabelWaist.load(deserializer);
      default: throw Exception('Unknown variant index for ChangeLabel: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ChangeLabel bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChangeLabel.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ChangeLabelWorkingWeight extends ChangeLabel {
  const ChangeLabelWorkingWeight(
  ) : super();

  static ChangeLabelWorkingWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelWorkingWeight(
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

    return other is ChangeLabelWorkingWeight;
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

    return fullString ?? 'ChangeLabelWorkingWeight';
  }
}

@immutable
class ChangeLabelMax extends ChangeLabel {
  const ChangeLabelMax({
    required this.kind,
  }) : super();

  static ChangeLabelMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelMax(
      kind: MaxKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final MaxKind kind;

  ChangeLabelMax copyWith({
    MaxKind? kind,
  }) {
    return ChangeLabelMax(
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    kind.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelMax
      && kind == other.kind;
  }

  @override
  int get hashCode => kind.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'kind: $kind'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeLabelMax';
  }
}

@immutable
class ChangeLabelDay extends ChangeLabel {
  const ChangeLabelDay({
    required this.number,
    required this.name,
  }) : super();

  static ChangeLabelDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelDay(
      number: deserializer.deserializeUint32(),
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int number;
  final String name;

  ChangeLabelDay copyWith({
    int? number,
    String? name,
  }) {
    return ChangeLabelDay(
      number: number ?? this.number,
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeUint32(number);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelDay
      && number == other.number
      && name == other.name;
  }

  @override
  int get hashCode => Object.hash(
        number,
        name,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'number: $number, '
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeLabelDay';
  }
}

@immutable
class ChangeLabelSet extends ChangeLabel {
  const ChangeLabelSet({
    required this.exercise,
    required this.number,
    required this.warmUp,
  }) : super();

  static ChangeLabelSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelSet(
      exercise: deserializer.deserializeString(),
      number: deserializer.deserializeUint32(),
      warmUp: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final int number;
  final bool warmUp;

  ChangeLabelSet copyWith({
    String? exercise,
    int? number,
    bool? warmUp,
  }) {
    return ChangeLabelSet(
      exercise: exercise ?? this.exercise,
      number: number ?? this.number,
      warmUp: warmUp ?? this.warmUp,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(exercise);
    serializer.serializeUint32(number);
    serializer.serializeBool(warmUp);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelSet
      && exercise == other.exercise
      && number == other.number
      && warmUp == other.warmUp;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        number,
        warmUp,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'number: $number, '
        'warmUp: $warmUp'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeLabelSet';
  }
}

@immutable
class ChangeLabelExercise extends ChangeLabel {
  const ChangeLabelExercise({
    required this.name,
  }) : super();

  static ChangeLabelExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelExercise(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ChangeLabelExercise copyWith({
    String? name,
  }) {
    return ChangeLabelExercise(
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

    return other is ChangeLabelExercise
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

    return fullString ?? 'ChangeLabelExercise';
  }
}

@immutable
class ChangeLabelDate extends ChangeLabel {
  const ChangeLabelDate(
  ) : super();

  static ChangeLabelDate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelDate(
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

    return other is ChangeLabelDate;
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

    return fullString ?? 'ChangeLabelDate';
  }
}

@immutable
class ChangeLabelWorkout extends ChangeLabel {
  const ChangeLabelWorkout({
    required this.name,
  }) : super();

  static ChangeLabelWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelWorkout(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ChangeLabelWorkout copyWith({
    String? name,
  }) {
    return ChangeLabelWorkout(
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

    return other is ChangeLabelWorkout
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

    return fullString ?? 'ChangeLabelWorkout';
  }
}

@immutable
class ChangeLabelNote extends ChangeLabel {
  const ChangeLabelNote(
  ) : super();

  static ChangeLabelNote load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelNote(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelNote;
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

    return fullString ?? 'ChangeLabelNote';
  }
}

@immutable
class ChangeLabelPreference extends ChangeLabel {
  const ChangeLabelPreference(
  ) : super();

  static ChangeLabelPreference load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelPreference(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelPreference;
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

    return fullString ?? 'ChangeLabelPreference';
  }
}

@immutable
class ChangeLabelProgramName extends ChangeLabel {
  const ChangeLabelProgramName(
  ) : super();

  static ChangeLabelProgramName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelProgramName(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelProgramName;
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

    return fullString ?? 'ChangeLabelProgramName';
  }
}

@immutable
class ChangeLabelPlanDay extends ChangeLabel {
  const ChangeLabelPlanDay({
    required this.weeks,
    required this.number,
    required this.name,
    required this.kind,
  }) : super();

  static ChangeLabelPlanDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelPlanDay(
      weeks: TraitHelpers.deserializeVectorU32(deserializer),
      number: deserializer.deserializeUint32(),
      name: deserializer.deserializeString(),
      kind: WeekKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<int> weeks;
  final int number;
  final String name;
  final WeekKind kind;

  ChangeLabelPlanDay copyWith({
    List<int>? weeks,
    int? number,
    String? name,
    WeekKind? kind,
  }) {
    return ChangeLabelPlanDay(
      weeks: weeks ?? this.weeks,
      number: number ?? this.number,
      name: name ?? this.name,
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    TraitHelpers.serializeVectorU32(weeks, serializer);
    serializer.serializeUint32(number);
    serializer.serializeString(name);
    kind.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelPlanDay
      && listEquals(weeks, other.weeks)
      && number == other.number
      && name == other.name
      && kind == other.kind;
  }

  @override
  int get hashCode => Object.hash(
        weeks,
        number,
        name,
        kind,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weeks: $weeks, '
        'number: $number, '
        'name: $name, '
        'kind: $kind'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeLabelPlanDay';
  }
}

@immutable
class ChangeLabelPlanSlot extends ChangeLabel {
  const ChangeLabelPlanSlot({
    required this.weeks,
    required this.day,
    required this.exercise,
  }) : super();

  static ChangeLabelPlanSlot load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelPlanSlot(
      weeks: TraitHelpers.deserializeVectorU32(deserializer),
      day: deserializer.deserializeUint32(),
      exercise: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<int> weeks;
  final int day;
  final String exercise;

  ChangeLabelPlanSlot copyWith({
    List<int>? weeks,
    int? day,
    String? exercise,
  }) {
    return ChangeLabelPlanSlot(
      weeks: weeks ?? this.weeks,
      day: day ?? this.day,
      exercise: exercise ?? this.exercise,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    TraitHelpers.serializeVectorU32(weeks, serializer);
    serializer.serializeUint32(day);
    serializer.serializeString(exercise);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelPlanSlot
      && listEquals(weeks, other.weeks)
      && day == other.day
      && exercise == other.exercise;
  }

  @override
  int get hashCode => Object.hash(
        weeks,
        day,
        exercise,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weeks: $weeks, '
        'day: $day, '
        'exercise: $exercise'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeLabelPlanSlot';
  }
}

@immutable
class ChangeLabelName extends ChangeLabel {
  const ChangeLabelName(
  ) : super();

  static ChangeLabelName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelName(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelName;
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

    return fullString ?? 'ChangeLabelName';
  }
}

@immutable
class ChangeLabelNameZh extends ChangeLabel {
  const ChangeLabelNameZh(
  ) : super();

  static ChangeLabelNameZh load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelNameZh(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelNameZh;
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

    return fullString ?? 'ChangeLabelNameZh';
  }
}

@immutable
class ChangeLabelEquipment extends ChangeLabel {
  const ChangeLabelEquipment(
  ) : super();

  static ChangeLabelEquipment load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelEquipment(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelEquipment;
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

    return fullString ?? 'ChangeLabelEquipment';
  }
}

@immutable
class ChangeLabelMuscles extends ChangeLabel {
  const ChangeLabelMuscles(
  ) : super();

  static ChangeLabelMuscles load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelMuscles(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelMuscles;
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

    return fullString ?? 'ChangeLabelMuscles';
  }
}

@immutable
class ChangeLabelMoreMuscles extends ChangeLabel {
  const ChangeLabelMoreMuscles(
  ) : super();

  static ChangeLabelMoreMuscles load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelMoreMuscles(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelMoreMuscles;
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

    return fullString ?? 'ChangeLabelMoreMuscles';
  }
}

@immutable
class ChangeLabelBrightness extends ChangeLabel {
  const ChangeLabelBrightness(
  ) : super();

  static ChangeLabelBrightness load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelBrightness(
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

    return other is ChangeLabelBrightness;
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

    return fullString ?? 'ChangeLabelBrightness';
  }
}

@immutable
class ChangeLabelColor extends ChangeLabel {
  const ChangeLabelColor({
    required this.part,
  }) : super();

  static ChangeLabelColor load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelColor(
      part: PalettePart.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PalettePart part;

  ChangeLabelColor copyWith({
    PalettePart? part,
  }) {
    return ChangeLabelColor(
      part: part ?? this.part,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    part.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelColor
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

    return fullString ?? 'ChangeLabelColor';
  }
}

@immutable
class ChangeLabelBodyWeight extends ChangeLabel {
  const ChangeLabelBodyWeight(
  ) : super();

  static ChangeLabelBodyWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelBodyWeight(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelBodyWeight;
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

    return fullString ?? 'ChangeLabelBodyWeight';
  }
}

@immutable
class ChangeLabelBodyFat extends ChangeLabel {
  const ChangeLabelBodyFat(
  ) : super();

  static ChangeLabelBodyFat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelBodyFat(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelBodyFat;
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

    return fullString ?? 'ChangeLabelBodyFat';
  }
}

@immutable
class ChangeLabelWaist extends ChangeLabel {
  const ChangeLabelWaist(
  ) : super();

  static ChangeLabelWaist load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeLabelWaist(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeLabelWaist;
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

    return fullString ?? 'ChangeLabelWaist';
  }
}
