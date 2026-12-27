// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Stall {
  const Stall();

  void serialize(BinarySerializer serializer);

  static Stall deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return StallStuck.load(deserializer);
      case 1:
        return StallAway.load(deserializer);
      default:
        throw Exception('Unknown variant index for Stall: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Stall bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Stall.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class StallStuck extends Stall {
  const StallStuck({
    required this.best,
    required this.since,
    required this.sessions,
    required this.days,
  }) : super();

  static StallStuck load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StallStuck(
      best: StrengthPoint.deserialize(deserializer),
      since: StrengthPoint.deserialize(deserializer),
      sessions: deserializer.deserializeUint32(),
      days: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final StrengthPoint best;
  final StrengthPoint since;
  final int sessions;
  final int days;

  StallStuck copyWith({
    StrengthPoint? best,
    StrengthPoint? since,
    int? sessions,
    int? days,
  }) {
    return StallStuck(
      best: best ?? this.best,
      since: since ?? this.since,
      sessions: sessions ?? this.sessions,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    best.serialize(serializer);
    since.serialize(serializer);
    serializer.serializeUint32(sessions);
    serializer.serializeUint32(days);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is StallStuck &&
        best == other.best &&
        since == other.since &&
        sessions == other.sessions &&
        days == other.days;
  }

  @override
  int get hashCode => Object.hash(
        best,
        since,
        sessions,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'best: $best, '
          'since: $since, '
          'sessions: $sessions, '
          'days: $days'
          ')';
      return true;
    }());

    return fullString ?? 'StallStuck';
  }
}

@immutable
class StallAway extends Stall {
  const StallAway({
    required this.lastAt,
    required this.days,
  }) : super();

  static StallAway load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StallAway(
      lastAt: deserializer.deserializeFloat64(),
      days: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double lastAt;
  final int days;

  StallAway copyWith({
    double? lastAt,
    int? days,
  }) {
    return StallAway(
      lastAt: lastAt ?? this.lastAt,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeFloat64(lastAt);
    serializer.serializeUint32(days);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is StallAway && lastAt == other.lastAt && days == other.days;
  }

  @override
  int get hashCode => Object.hash(
        lastAt,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lastAt: $lastAt, '
          'days: $days'
          ')';
      return true;
    }());

    return fullString ?? 'StallAway';
  }
}
