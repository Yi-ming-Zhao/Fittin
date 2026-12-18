// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Response {
  const Response();

  void serialize(BinarySerializer serializer);

  static Response deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ResponseAbout.load(deserializer);
      case 1: return ResponseSettings.load(deserializer);
      case 2: return ResponseBarLoad.load(deserializer);
      case 3: return ResponseFailed.load(deserializer);
      default: throw Exception('Unknown variant index for Response: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Response bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Response.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ResponseAbout extends Response {
  const ResponseAbout({
    required this.value,
  }) : super();

  static ResponseAbout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAbout(
      value: About.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final About value;

  ResponseAbout copyWith({
    About? value,
  }) {
    return ResponseAbout(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAbout
      && value == other.value;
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

    return fullString ?? 'ResponseAbout';
  }
}

@immutable
class ResponseSettings extends Response {
  const ResponseSettings({
    required this.value,
  }) : super();

  static ResponseSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSettings(
      value: Settings.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Settings value;

  ResponseSettings copyWith({
    Settings? value,
  }) {
    return ResponseSettings(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSettings
      && value == other.value;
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

    return fullString ?? 'ResponseSettings';
  }
}

@immutable
class ResponseBarLoad extends Response {
  const ResponseBarLoad({
    required this.value,
  }) : super();

  static ResponseBarLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBarLoad(
      value: BarLoad.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final BarLoad value;

  ResponseBarLoad copyWith({
    BarLoad? value,
  }) {
    return ResponseBarLoad(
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

    return other is ResponseBarLoad
      && value == other.value;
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

    return fullString ?? 'ResponseBarLoad';
  }
}

@immutable
class ResponseFailed extends Response {
  const ResponseFailed({
    required this.value,
  }) : super();

  static ResponseFailed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFailed(
      value: Failure.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Failure value;

  ResponseFailed copyWith({
    Failure? value,
  }) {
    return ResponseFailed(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFailed
      && value == other.value;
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

    return fullString ?? 'ResponseFailed';
  }
}
