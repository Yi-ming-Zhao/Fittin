// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ExportFormat {
  const ExportFormat();

  void serialize(BinarySerializer serializer);

  static ExportFormat deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ExportFormatJson.load(deserializer);
      case 1:
        return ExportFormatCsv.load(deserializer);
      default:
        throw Exception('Unknown variant index for ExportFormat: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static ExportFormat bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExportFormat.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ExportFormatJson extends ExportFormat {
  const ExportFormatJson() : super();

  static ExportFormatJson load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExportFormatJson();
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

    return other is ExportFormatJson;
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

    return fullString ?? 'ExportFormatJson';
  }
}

@immutable
class ExportFormatCsv extends ExportFormat {
  const ExportFormatCsv() : super();

  static ExportFormatCsv load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExportFormatCsv();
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

    return other is ExportFormatCsv;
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

    return fullString ?? 'ExportFormatCsv';
  }
}
