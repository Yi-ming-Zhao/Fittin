// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ChangeValue {
  const ChangeValue();

  void serialize(BinarySerializer serializer);

  static ChangeValue deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ChangeValueWeight.load(deserializer);
      case 1: return ChangeValueSet.load(deserializer);
      case 2: return ChangeValueSets.load(deserializer);
      case 3: return ChangeValueNotDone.load(deserializer);
      case 4: return ChangeValueLeftOut.load(deserializer);
      case 5: return ChangeValueTime.load(deserializer);
      case 6: return ChangeValueText.load(deserializer);
      case 7: return ChangeValueEquipment.load(deserializer);
      case 8: return ChangeValueMuscles.load(deserializer);
      case 9: return ChangeValueDark.load(deserializer);
      case 10: return ChangeValueColor.load(deserializer);
      case 11: return ChangeValuePercent.load(deserializer);
      case 12: return ChangeValueLength.load(deserializer);
      default: throw Exception('Unknown variant index for ChangeValue: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ChangeValue bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChangeValue.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ChangeValueWeight extends ChangeValue {
  const ChangeValueWeight({
    required this.value,
  }) : super();

  static ChangeValueWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueWeight(
      value: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight value;

  ChangeValueWeight copyWith({
    Weight? value,
  }) {
    return ChangeValueWeight(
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

    return other is ChangeValueWeight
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

    return fullString ?? 'ChangeValueWeight';
  }
}

@immutable
class ChangeValueSet extends ChangeValue {
  const ChangeValueSet({
    required this.done,
    required this.timed,
  }) : super();

  static ChangeValueSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueSet(
      done: DoneSet.deserialize(deserializer),
      timed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final DoneSet done;
  final bool timed;

  ChangeValueSet copyWith({
    DoneSet? done,
    bool? timed,
  }) {
    return ChangeValueSet(
      done: done ?? this.done,
      timed: timed ?? this.timed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    done.serialize(serializer);
    serializer.serializeBool(timed);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueSet
      && done == other.done
      && timed == other.timed;
  }

  @override
  int get hashCode => Object.hash(
        done,
        timed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'done: $done, '
        'timed: $timed'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeValueSet';
  }
}

@immutable
class ChangeValueSets extends ChangeValue {
  const ChangeValueSets({
    required this.done,
  }) : super();

  static ChangeValueSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueSets(
      done: TraitHelpers.deserializeVectorDoneSet(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<DoneSet> done;

  ChangeValueSets copyWith({
    List<DoneSet>? done,
  }) {
    return ChangeValueSets(
      done: done ?? this.done,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    TraitHelpers.serializeVectorDoneSet(done, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueSets
      && listEquals(done, other.done);
  }

  @override
  int get hashCode => done.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'done: $done'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeValueSets';
  }
}

@immutable
class ChangeValueNotDone extends ChangeValue {
  const ChangeValueNotDone(
  ) : super();

  static ChangeValueNotDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueNotDone(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueNotDone;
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

    return fullString ?? 'ChangeValueNotDone';
  }
}

@immutable
class ChangeValueLeftOut extends ChangeValue {
  const ChangeValueLeftOut(
  ) : super();

  static ChangeValueLeftOut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueLeftOut(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueLeftOut;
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

    return fullString ?? 'ChangeValueLeftOut';
  }
}

@immutable
class ChangeValueTime extends ChangeValue {
  const ChangeValueTime({
    required this.at,
  }) : super();

  static ChangeValueTime load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueTime(
      at: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double at;

  ChangeValueTime copyWith({
    double? at,
  }) {
    return ChangeValueTime(
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeFloat64(at);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueTime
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

    return fullString ?? 'ChangeValueTime';
  }
}

@immutable
class ChangeValueText extends ChangeValue {
  const ChangeValueText({
    required this.value,
  }) : super();

  static ChangeValueText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueText(
      value: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String value;

  ChangeValueText copyWith({
    String? value,
  }) {
    return ChangeValueText(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.serializeString(value);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueText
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

    return fullString ?? 'ChangeValueText';
  }
}

@immutable
class ChangeValueEquipment extends ChangeValue {
  const ChangeValueEquipment({
    required this.value,
  }) : super();

  static ChangeValueEquipment load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueEquipment(
      value: EquipmentKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final EquipmentKind value;

  ChangeValueEquipment copyWith({
    EquipmentKind? value,
  }) {
    return ChangeValueEquipment(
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

    return other is ChangeValueEquipment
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

    return fullString ?? 'ChangeValueEquipment';
  }
}

@immutable
class ChangeValueMuscles extends ChangeValue {
  const ChangeValueMuscles({
    required this.value,
  }) : super();

  static ChangeValueMuscles load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueMuscles(
      value: TraitHelpers.deserializeVectorMuscle(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<Muscle> value;

  ChangeValueMuscles copyWith({
    List<Muscle>? value,
  }) {
    return ChangeValueMuscles(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    TraitHelpers.serializeVectorMuscle(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueMuscles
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

    return fullString ?? 'ChangeValueMuscles';
  }
}

@immutable
class ChangeValueDark extends ChangeValue {
  const ChangeValueDark({
    required this.value,
  }) : super();

  static ChangeValueDark load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueDark(
      value: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final bool value;

  ChangeValueDark copyWith({
    bool? value,
  }) {
    return ChangeValueDark(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.serializeBool(value);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueDark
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

    return fullString ?? 'ChangeValueDark';
  }
}

@immutable
class ChangeValueColor extends ChangeValue {
  const ChangeValueColor({
    required this.value,
  }) : super();

  static ChangeValueColor load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueColor(
      value: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String value;

  ChangeValueColor copyWith({
    String? value,
  }) {
    return ChangeValueColor(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.serializeString(value);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueColor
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

    return fullString ?? 'ChangeValueColor';
  }
}

@immutable
class ChangeValuePercent extends ChangeValue {
  const ChangeValuePercent({
    required this.value,
  }) : super();

  static ChangeValuePercent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValuePercent(
      value: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double value;

  ChangeValuePercent copyWith({
    double? value,
  }) {
    return ChangeValuePercent(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.serializeFloat64(value);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValuePercent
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

    return fullString ?? 'ChangeValuePercent';
  }
}

@immutable
class ChangeValueLength extends ChangeValue {
  const ChangeValueLength({
    required this.value,
  }) : super();

  static ChangeValueLength load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeValueLength(
      value: Length.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Length value;

  ChangeValueLength copyWith({
    Length? value,
  }) {
    return ChangeValueLength(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeValueLength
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

    return fullString ?? 'ChangeValueLength';
  }
}
