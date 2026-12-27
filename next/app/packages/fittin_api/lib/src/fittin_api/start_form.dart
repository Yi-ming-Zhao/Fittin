// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class StartForm {
  const StartForm();

  void serialize(BinarySerializer serializer);

  static StartForm deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return StartFormAsk.load(deserializer);
      case 1:
        return StartFormWeight.load(deserializer);
      case 2:
        return StartFormOfMax.load(deserializer);
      case 3:
        return StartFormOfTrack.load(deserializer);
      default:
        throw Exception('Unknown variant index for StartForm: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static StartForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = StartForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class StartFormAsk extends StartForm {
  const StartFormAsk() : super();

  static StartFormAsk load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StartFormAsk();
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

    return other is StartFormAsk;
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

    return fullString ?? 'StartFormAsk';
  }
}

@immutable
class StartFormWeight extends StartForm {
  const StartFormWeight({
    required this.weight,
  }) : super();

  static StartFormWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StartFormWeight(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  StartFormWeight copyWith({
    Weight? weight,
  }) {
    return StartFormWeight(
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is StartFormWeight && weight == other.weight;
  }

  @override
  int get hashCode => weight.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight'
          ')';
      return true;
    }());

    return fullString ?? 'StartFormWeight';
  }
}

@immutable
class StartFormOfMax extends StartForm {
  const StartFormOfMax({
    required this.lift,
    required this.percent,
  }) : super();

  static StartFormOfMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StartFormOfMax(
      lift: deserializer.deserializeString(),
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;
  final double percent;

  StartFormOfMax copyWith({
    String? lift,
    double? percent,
  }) {
    return StartFormOfMax(
      lift: lift ?? this.lift,
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(lift);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is StartFormOfMax && lift == other.lift && percent == other.percent;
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

    return fullString ?? 'StartFormOfMax';
  }
}

@immutable
class StartFormOfTrack extends StartForm {
  const StartFormOfTrack({
    required this.track,
    required this.percent,
  }) : super();

  static StartFormOfTrack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StartFormOfTrack(
      track: deserializer.deserializeString(),
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String track;
  final double percent;

  StartFormOfTrack copyWith({
    String? track,
    double? percent,
  }) {
    return StartFormOfTrack(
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

    return other is StartFormOfTrack && track == other.track && percent == other.percent;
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

    return fullString ?? 'StartFormOfTrack';
  }
}
