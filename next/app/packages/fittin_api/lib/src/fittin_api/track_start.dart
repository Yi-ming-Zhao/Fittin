// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TrackStart {
  const TrackStart();

  void serialize(BinarySerializer serializer);

  static TrackStart deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return TrackStartAsk.load(deserializer);
      case 1:
        return TrackStartWeight.load(deserializer);
      case 2:
        return TrackStartOfMax.load(deserializer);
      case 3:
        return TrackStartOfTrack.load(deserializer);
      default:
        throw Exception('Unknown variant index for TrackStart: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static TrackStart bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrackStart.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class TrackStartAsk extends TrackStart {
  const TrackStartAsk() : super();

  static TrackStartAsk load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackStartAsk();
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

    return other is TrackStartAsk;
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

    return fullString ?? 'TrackStartAsk';
  }
}

@immutable
class TrackStartWeight extends TrackStart {
  const TrackStartWeight({
    required this.weight,
  }) : super();

  static TrackStartWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackStartWeight(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  TrackStartWeight copyWith({
    Weight? weight,
  }) {
    return TrackStartWeight(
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

    return other is TrackStartWeight && weight == other.weight;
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

    return fullString ?? 'TrackStartWeight';
  }
}

@immutable
class TrackStartOfMax extends TrackStart {
  const TrackStartOfMax({
    required this.share,
    required this.lift,
    required this.kind,
  }) : super();

  static TrackStartOfMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackStartOfMax(
      share: deserializer.deserializeFloat64(),
      lift: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final String lift;
  final MaxKind kind;

  TrackStartOfMax copyWith({
    double? share,
    String? lift,
    MaxKind? kind,
  }) {
    return TrackStartOfMax(
      share: share ?? this.share,
      lift: lift ?? this.lift,
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeFloat64(share);
    serializer.serializeString(lift);
    kind.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TrackStartOfMax &&
        share == other.share &&
        lift == other.lift &&
        kind == other.kind;
  }

  @override
  int get hashCode => Object.hash(
        share,
        lift,
        kind,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'share: $share, '
          'lift: $lift, '
          'kind: $kind'
          ')';
      return true;
    }());

    return fullString ?? 'TrackStartOfMax';
  }
}

@immutable
class TrackStartOfTrack extends TrackStart {
  const TrackStartOfTrack({
    required this.share,
    required this.track,
  }) : super();

  static TrackStartOfTrack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackStartOfTrack(
      share: deserializer.deserializeFloat64(),
      track: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final String track;

  TrackStartOfTrack copyWith({
    double? share,
    String? track,
  }) {
    return TrackStartOfTrack(
      share: share ?? this.share,
      track: track ?? this.track,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeFloat64(share);
    serializer.serializeString(track);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TrackStartOfTrack && share == other.share && track == other.track;
  }

  @override
  int get hashCode => Object.hash(
        share,
        track,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'share: $share, '
          'track: $track'
          ')';
      return true;
    }());

    return fullString ?? 'TrackStartOfTrack';
  }
}
