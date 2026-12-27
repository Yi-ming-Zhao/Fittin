// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Target {
  const Target();

  void serialize(BinarySerializer serializer);

  static Target deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return TargetOpen.load(deserializer);
      case 1:
        return TargetMissing.load(deserializer);
      case 2:
        return TargetLoad.load(deserializer);
      default:
        throw Exception('Unknown variant index for Target: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Target bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Target.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class TargetOpen extends Target {
  const TargetOpen() : super();

  static TargetOpen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TargetOpen();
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

    return other is TargetOpen;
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

    return fullString ?? 'TargetOpen';
  }
}

@immutable
class TargetMissing extends Target {
  const TargetMissing({
    required this.what,
  }) : super();

  static TargetMissing load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TargetMissing(
      what: Missing.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Missing what;

  TargetMissing copyWith({
    Missing? what,
  }) {
    return TargetMissing(
      what: what ?? this.what,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    what.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TargetMissing && what == other.what;
  }

  @override
  int get hashCode => what.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'what: $what'
          ')';
      return true;
    }());

    return fullString ?? 'TargetMissing';
  }
}

@immutable
class TargetLoad extends Target {
  const TargetLoad({
    required this.value,
  }) : super();

  static TargetLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TargetLoad(
      value: Load.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Load value;

  TargetLoad copyWith({
    Load? value,
  }) {
    return TargetLoad(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TargetLoad && value == other.value;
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

    return fullString ?? 'TargetLoad';
  }
}
