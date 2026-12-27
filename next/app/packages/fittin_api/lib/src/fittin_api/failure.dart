// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Failure {
  const Failure();

  void serialize(BinarySerializer serializer);

  static Failure deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return FailureBadRequest.load(deserializer);
      case 1:
        return FailureStorage.load(deserializer);
      case 2:
        return FailureBug.load(deserializer);
      default:
        throw Exception('Unknown variant index for Failure: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Failure bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Failure.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class FailureBadRequest extends Failure {
  const FailureBadRequest({
    required this.detail,
  }) : super();

  static FailureBadRequest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FailureBadRequest(
      detail: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String detail;

  FailureBadRequest copyWith({
    String? detail,
  }) {
    return FailureBadRequest(
      detail: detail ?? this.detail,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(detail);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FailureBadRequest && detail == other.detail;
  }

  @override
  int get hashCode => detail.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'detail: $detail'
          ')';
      return true;
    }());

    return fullString ?? 'FailureBadRequest';
  }
}

@immutable
class FailureStorage extends Failure {
  const FailureStorage({
    required this.detail,
  }) : super();

  static FailureStorage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FailureStorage(
      detail: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String detail;

  FailureStorage copyWith({
    String? detail,
  }) {
    return FailureStorage(
      detail: detail ?? this.detail,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(detail);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FailureStorage && detail == other.detail;
  }

  @override
  int get hashCode => detail.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'detail: $detail'
          ')';
      return true;
    }());

    return fullString ?? 'FailureStorage';
  }
}

@immutable
class FailureBug extends Failure {
  const FailureBug({
    required this.detail,
  }) : super();

  static FailureBug load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FailureBug(
      detail: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String detail;

  FailureBug copyWith({
    String? detail,
  }) {
    return FailureBug(
      detail: detail ?? this.detail,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(detail);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FailureBug && detail == other.detail;
  }

  @override
  int get hashCode => detail.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'detail: $detail'
          ')';
      return true;
    }());

    return fullString ?? 'FailureBug';
  }
}
