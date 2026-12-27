// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Reps {
  const Reps();

  void serialize(BinarySerializer serializer);

  static Reps deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return RepsFixed.load(deserializer);
      case 1:
        return RepsRange.load(deserializer);
      case 2:
        return RepsAmrap.load(deserializer);
      case 3:
        return RepsSeconds.load(deserializer);
      default:
        throw Exception('Unknown variant index for Reps: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Reps bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Reps.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class RepsFixed extends Reps {
  const RepsFixed({
    required this.reps,
  }) : super();

  static RepsFixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RepsFixed(
      reps: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int reps;

  RepsFixed copyWith({
    int? reps,
  }) {
    return RepsFixed(
      reps: reps ?? this.reps,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeUint32(reps);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RepsFixed && reps == other.reps;
  }

  @override
  int get hashCode => reps.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'reps: $reps'
          ')';
      return true;
    }());

    return fullString ?? 'RepsFixed';
  }
}

@immutable
class RepsRange extends Reps {
  const RepsRange({
    required this.min,
    required this.max,
  }) : super();

  static RepsRange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RepsRange(
      min: deserializer.deserializeUint32(),
      max: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int min;
  final int max;

  RepsRange copyWith({
    int? min,
    int? max,
  }) {
    return RepsRange(
      min: min ?? this.min,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeUint32(min);
    serializer.serializeUint32(max);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RepsRange && min == other.min && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        min,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'min: $min, '
          'max: $max'
          ')';
      return true;
    }());

    return fullString ?? 'RepsRange';
  }
}

@immutable
class RepsAmrap extends Reps {
  const RepsAmrap({
    required this.min,
    this.cap,
  }) : super();

  static RepsAmrap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RepsAmrap(
      min: deserializer.deserializeUint32(),
      cap: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int min;
  final int? cap;

  RepsAmrap copyWith({
    int? min,
    int? Function()? cap,
  }) {
    return RepsAmrap(
      min: min ?? this.min,
      cap: cap == null ? this.cap : cap(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeUint32(min);
    TraitHelpers.serializeOptionU32(cap, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RepsAmrap && min == other.min && cap == other.cap;
  }

  @override
  int get hashCode => Object.hash(
        min,
        cap,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'min: $min, '
          'cap: $cap'
          ')';
      return true;
    }());

    return fullString ?? 'RepsAmrap';
  }
}

@immutable
class RepsSeconds extends Reps {
  const RepsSeconds({
    required this.seconds,
  }) : super();

  static RepsSeconds load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RepsSeconds(
      seconds: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int seconds;

  RepsSeconds copyWith({
    int? seconds,
  }) {
    return RepsSeconds(
      seconds: seconds ?? this.seconds,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeUint32(seconds);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RepsSeconds && seconds == other.seconds;
  }

  @override
  int get hashCode => seconds.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'seconds: $seconds'
          ')';
      return true;
    }());

    return fullString ?? 'RepsSeconds';
  }
}
