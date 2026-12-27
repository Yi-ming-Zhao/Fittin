// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class RecordingEvent {
  const RecordingEvent();

  void serialize(BinarySerializer serializer);

  static RecordingEvent deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return RecordingEventFix.load(deserializer);
      case 1: return RecordingEventPause.load(deserializer);
      case 2: return RecordingEventResume.load(deserializer);
      case 3: return RecordingEventInterrupt.load(deserializer);
      case 4: return RecordingEventLap.load(deserializer);
      case 5: return RecordingEventAutoPause.load(deserializer);
      case 6: return RecordingEventFinish.load(deserializer);
      default: throw Exception('Unknown variant index for RecordingEvent: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static RecordingEvent bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RecordingEvent.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class RecordingEventFix extends RecordingEvent {
  const RecordingEventFix({
    required this.lat,
    required this.lon,
    required this.at,
    required this.accuracy,
    this.altitude,
  }) : super();

  static RecordingEventFix load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventFix(
      lat: deserializer.deserializeFloat64(),
      lon: deserializer.deserializeFloat64(),
      at: deserializer.deserializeFloat64(),
      accuracy: deserializer.deserializeFloat64(),
      altitude: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double lat;
  final double lon;
  final double at;
  final double accuracy;
  final double? altitude;

  RecordingEventFix copyWith({
    double? lat,
    double? lon,
    double? at,
    double? accuracy,
    double? Function()? altitude,
  }) {
    return RecordingEventFix(
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      at: at ?? this.at,
      accuracy: accuracy ?? this.accuracy,
      altitude: altitude == null ? this.altitude : altitude(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeFloat64(lat);
    serializer.serializeFloat64(lon);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(accuracy);
    TraitHelpers.serializeOptionF64(altitude, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RecordingEventFix
      && lat == other.lat
      && lon == other.lon
      && at == other.at
      && accuracy == other.accuracy
      && altitude == other.altitude;
  }

  @override
  int get hashCode => Object.hash(
        lat,
        lon,
        at,
        accuracy,
        altitude,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lat: $lat, '
        'lon: $lon, '
        'at: $at, '
        'accuracy: $accuracy, '
        'altitude: $altitude'
        ')';
      return true;
    }());

    return fullString ?? 'RecordingEventFix';
  }
}

@immutable
class RecordingEventPause extends RecordingEvent {
  const RecordingEventPause(
  ) : super();

  static RecordingEventPause load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventPause(
    );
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

    return other is RecordingEventPause;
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

    return fullString ?? 'RecordingEventPause';
  }
}

@immutable
class RecordingEventResume extends RecordingEvent {
  const RecordingEventResume(
  ) : super();

  static RecordingEventResume load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventResume(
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

    return other is RecordingEventResume;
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

    return fullString ?? 'RecordingEventResume';
  }
}

@immutable
class RecordingEventInterrupt extends RecordingEvent {
  const RecordingEventInterrupt(
  ) : super();

  static RecordingEventInterrupt load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventInterrupt(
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

    return other is RecordingEventInterrupt;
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

    return fullString ?? 'RecordingEventInterrupt';
  }
}

@immutable
class RecordingEventLap extends RecordingEvent {
  const RecordingEventLap(
  ) : super();

  static RecordingEventLap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventLap(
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

    return other is RecordingEventLap;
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

    return fullString ?? 'RecordingEventLap';
  }
}

@immutable
class RecordingEventAutoPause extends RecordingEvent {
  const RecordingEventAutoPause({
    required this.on,
  }) : super();

  static RecordingEventAutoPause load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventAutoPause(
      on: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final bool on;

  RecordingEventAutoPause copyWith({
    bool? on,
  }) {
    return RecordingEventAutoPause(
      on: on ?? this.on,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeBool(on);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RecordingEventAutoPause
      && on == other.on;
  }

  @override
  int get hashCode => on.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'on: $on'
        ')';
      return true;
    }());

    return fullString ?? 'RecordingEventAutoPause';
  }
}

@immutable
class RecordingEventFinish extends RecordingEvent {
  const RecordingEventFinish(
  ) : super();

  static RecordingEventFinish load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingEventFinish(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RecordingEventFinish;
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

    return fullString ?? 'RecordingEventFinish';
  }
}
