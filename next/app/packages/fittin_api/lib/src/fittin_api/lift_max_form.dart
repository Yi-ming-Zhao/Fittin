// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LiftMaxForm {
  const LiftMaxForm();

  void serialize(BinarySerializer serializer);

  static LiftMaxForm deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return LiftMaxFormOwn.load(deserializer);
      case 1:
        return LiftMaxFormOfLift.load(deserializer);
      default:
        throw Exception('Unknown variant index for LiftMaxForm: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static LiftMaxForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LiftMaxForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class LiftMaxFormOwn extends LiftMaxForm {
  const LiftMaxFormOwn({
    required this.kind,
  }) : super();

  static LiftMaxFormOwn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftMaxFormOwn(
      kind: MaxKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final MaxKind kind;

  LiftMaxFormOwn copyWith({
    MaxKind? kind,
  }) {
    return LiftMaxFormOwn(
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    kind.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is LiftMaxFormOwn && kind == other.kind;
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

    return fullString ?? 'LiftMaxFormOwn';
  }
}

@immutable
class LiftMaxFormOfLift extends LiftMaxForm {
  const LiftMaxFormOfLift({
    required this.lift,
    required this.percent,
  }) : super();

  static LiftMaxFormOfLift load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftMaxFormOfLift(
      lift: deserializer.deserializeString(),
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;
  final double percent;

  LiftMaxFormOfLift copyWith({
    String? lift,
    double? percent,
  }) {
    return LiftMaxFormOfLift(
      lift: lift ?? this.lift,
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(lift);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is LiftMaxFormOfLift && lift == other.lift && percent == other.percent;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        percent,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'percent: $percent'
          ')';
      return true;
    }());

    return fullString ?? 'LiftMaxFormOfLift';
  }
}
