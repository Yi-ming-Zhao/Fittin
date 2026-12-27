// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class SuggestionBasis {
  const SuggestionBasis();

  void serialize(BinarySerializer serializer);

  static SuggestionBasis deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return SuggestionBasisSameReps.load(deserializer);
      case 1:
        return SuggestionBasisActualMax.load(deserializer);
      case 2:
        return SuggestionBasisEstimatedMax.load(deserializer);
      case 3:
        return SuggestionBasisMainLift.load(deserializer);
      default:
        throw Exception('Unknown variant index for SuggestionBasis: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static SuggestionBasis bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SuggestionBasis.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class SuggestionBasisSameReps extends SuggestionBasis {
  const SuggestionBasisSameReps() : super();

  static SuggestionBasisSameReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SuggestionBasisSameReps();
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

    return other is SuggestionBasisSameReps;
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

    return fullString ?? 'SuggestionBasisSameReps';
  }
}

@immutable
class SuggestionBasisActualMax extends SuggestionBasis {
  const SuggestionBasisActualMax() : super();

  static SuggestionBasisActualMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SuggestionBasisActualMax();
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

    return other is SuggestionBasisActualMax;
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

    return fullString ?? 'SuggestionBasisActualMax';
  }
}

@immutable
class SuggestionBasisEstimatedMax extends SuggestionBasis {
  const SuggestionBasisEstimatedMax() : super();

  static SuggestionBasisEstimatedMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SuggestionBasisEstimatedMax();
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

    return other is SuggestionBasisEstimatedMax;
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

    return fullString ?? 'SuggestionBasisEstimatedMax';
  }
}

@immutable
class SuggestionBasisMainLift extends SuggestionBasis {
  const SuggestionBasisMainLift({
    required this.lift,
    required this.percent,
  }) : super();

  static SuggestionBasisMainLift load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SuggestionBasisMainLift(
      lift: ExerciseName.deserialize(deserializer),
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExerciseName lift;
  final double percent;

  SuggestionBasisMainLift copyWith({
    ExerciseName? lift,
    double? percent,
  }) {
    return SuggestionBasisMainLift(
      lift: lift ?? this.lift,
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    lift.serialize(serializer);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is SuggestionBasisMainLift && lift == other.lift && percent == other.percent;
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

    return fullString ?? 'SuggestionBasisMainLift';
  }
}
