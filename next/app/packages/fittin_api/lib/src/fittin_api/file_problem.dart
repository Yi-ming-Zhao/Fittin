// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class FileProblem {
  const FileProblem();

  void serialize(BinarySerializer serializer);

  static FileProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return FileProblemNotOurs.load(deserializer);
      case 1: return FileProblemNewer.load(deserializer);
      case 2: return FileProblemDamaged.load(deserializer);
      default: throw Exception('Unknown variant index for FileProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static FileProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FileProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class FileProblemNotOurs extends FileProblem {
  const FileProblemNotOurs(
  ) : super();

  static FileProblemNotOurs load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileProblemNotOurs(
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

    return other is FileProblemNotOurs;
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

    return fullString ?? 'FileProblemNotOurs';
  }
}

@immutable
class FileProblemNewer extends FileProblem {
  const FileProblemNewer(
  ) : super();

  static FileProblemNewer load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileProblemNewer(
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

    return other is FileProblemNewer;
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

    return fullString ?? 'FileProblemNewer';
  }
}

@immutable
class FileProblemDamaged extends FileProblem {
  const FileProblemDamaged({
    required this.detail,
  }) : super();

  static FileProblemDamaged load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileProblemDamaged(
      detail: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String detail;

  FileProblemDamaged copyWith({
    String? detail,
  }) {
    return FileProblemDamaged(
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

    return other is FileProblemDamaged
      && detail == other.detail;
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

    return fullString ?? 'FileProblemDamaged';
  }
}
