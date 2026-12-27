// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class FirstWeightSource {
  const FirstWeightSource();

  void serialize(BinarySerializer serializer);

  static FirstWeightSource deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return FirstWeightSourceEntered.load(deserializer);
      case 1:
        return FirstWeightSourceProgram.load(deserializer);
      case 2:
        return FirstWeightSourceOfMax.load(deserializer);
      case 3:
        return FirstWeightSourceOfTrack.load(deserializer);
      case 4:
        return FirstWeightSourceSuggested.load(deserializer);
      case 5:
        return FirstWeightSourceUnknown.load(deserializer);
      default:
        throw Exception('Unknown variant index for FirstWeightSource: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static FirstWeightSource bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FirstWeightSource.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class FirstWeightSourceEntered extends FirstWeightSource {
  const FirstWeightSourceEntered() : super();

  static FirstWeightSourceEntered load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeightSourceEntered();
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

    return other is FirstWeightSourceEntered;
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

    return fullString ?? 'FirstWeightSourceEntered';
  }
}

@immutable
class FirstWeightSourceProgram extends FirstWeightSource {
  const FirstWeightSourceProgram() : super();

  static FirstWeightSourceProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeightSourceProgram();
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

    return other is FirstWeightSourceProgram;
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

    return fullString ?? 'FirstWeightSourceProgram';
  }
}

@immutable
class FirstWeightSourceOfMax extends FirstWeightSource {
  const FirstWeightSourceOfMax({
    required this.lift,
    required this.percent,
    this.max,
  }) : super();

  static FirstWeightSourceOfMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeightSourceOfMax(
      lift: deserializer.deserializeString(),
      percent: deserializer.deserializeFloat64(),
      max: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;
  final double percent;
  final Weight? max;

  FirstWeightSourceOfMax copyWith({
    String? lift,
    double? percent,
    Weight? Function()? max,
  }) {
    return FirstWeightSourceOfMax(
      lift: lift ?? this.lift,
      percent: percent ?? this.percent,
      max: max == null ? this.max : max(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(lift);
    serializer.serializeFloat64(percent);
    TraitHelpers.serializeOptionWeight(max, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FirstWeightSourceOfMax &&
        lift == other.lift &&
        percent == other.percent &&
        max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        percent,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'percent: $percent, '
          'max: $max'
          ')';
      return true;
    }());

    return fullString ?? 'FirstWeightSourceOfMax';
  }
}

@immutable
class FirstWeightSourceOfTrack extends FirstWeightSource {
  const FirstWeightSourceOfTrack({
    required this.track,
    required this.percent,
  }) : super();

  static FirstWeightSourceOfTrack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeightSourceOfTrack(
      track: deserializer.deserializeString(),
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String track;
  final double percent;

  FirstWeightSourceOfTrack copyWith({
    String? track,
    double? percent,
  }) {
    return FirstWeightSourceOfTrack(
      track: track ?? this.track,
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(track);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FirstWeightSourceOfTrack && track == other.track && percent == other.percent;
  }

  @override
  int get hashCode => Object.hash(
        track,
        percent,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'track: $track, '
          'percent: $percent'
          ')';
      return true;
    }());

    return fullString ?? 'FirstWeightSourceOfTrack';
  }
}

@immutable
class FirstWeightSourceSuggested extends FirstWeightSource {
  const FirstWeightSourceSuggested({
    required this.value,
  }) : super();

  static FirstWeightSourceSuggested load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeightSourceSuggested(
      value: Suggestion.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Suggestion value;

  FirstWeightSourceSuggested copyWith({
    Suggestion? value,
  }) {
    return FirstWeightSourceSuggested(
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

    return other is FirstWeightSourceSuggested && value == other.value;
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

    return fullString ?? 'FirstWeightSourceSuggested';
  }
}

@immutable
class FirstWeightSourceUnknown extends FirstWeightSource {
  const FirstWeightSourceUnknown({
    required this.why,
  }) : super();

  static FirstWeightSourceUnknown load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeightSourceUnknown(
      why: NoSuggestion.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final NoSuggestion why;

  FirstWeightSourceUnknown copyWith({
    NoSuggestion? why,
  }) {
    return FirstWeightSourceUnknown(
      why: why ?? this.why,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    why.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FirstWeightSourceUnknown && why == other.why;
  }

  @override
  int get hashCode => why.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'why: $why'
          ')';
      return true;
    }());

    return fullString ?? 'FirstWeightSourceUnknown';
  }
}
