// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Request {
  const Request();

  void serialize(BinarySerializer serializer);

  static Request deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return RequestAbout.load(deserializer);
      case 1: return RequestSettings.load(deserializer);
      case 2: return RequestSetUnit.load(deserializer);
      case 3: return RequestLoadBar.load(deserializer);
      default: throw Exception('Unknown variant index for Request: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Request bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Request.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class RequestAbout extends Request {
  const RequestAbout(
  ) : super();

  static RequestAbout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAbout(
    );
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

    return other is RequestAbout;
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

    return fullString ?? 'RequestAbout';
  }
}

@immutable
class RequestSettings extends Request {
  const RequestSettings(
  ) : super();

  static RequestSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSettings(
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

    return other is RequestSettings;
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

    return fullString ?? 'RequestSettings';
  }
}

@immutable
class RequestSetUnit extends Request {
  const RequestSetUnit({
    required this.unit,
  }) : super();

  static RequestSetUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetUnit(
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WeightUnit unit;

  RequestSetUnit copyWith({
    WeightUnit? unit,
  }) {
    return RequestSetUnit(
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    unit.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetUnit
      && unit == other.unit;
  }

  @override
  int get hashCode => unit.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetUnit';
  }
}

@immutable
class RequestLoadBar extends Request {
  const RequestLoadBar({
    required this.wanted,
  }) : super();

  static RequestLoadBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLoadBar(
      wanted: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight wanted;

  RequestLoadBar copyWith({
    Weight? wanted,
  }) {
    return RequestLoadBar(
      wanted: wanted ?? this.wanted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    wanted.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLoadBar
      && wanted == other.wanted;
  }

  @override
  int get hashCode => wanted.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'wanted: $wanted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestLoadBar';
  }
}
