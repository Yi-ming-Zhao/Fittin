// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ImportFormat {
  const ImportFormat();

  void serialize(BinarySerializer serializer);

  static ImportFormat deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ImportFormatGpx.load(deserializer);
      case 1: return ImportFormatTcx.load(deserializer);
      case 2: return ImportFormatFit.load(deserializer);
      case 3: return ImportFormatCsv.load(deserializer);
      default: throw Exception('Unknown variant index for ImportFormat: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ImportFormat bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportFormat.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ImportFormatGpx extends ImportFormat {
  const ImportFormatGpx(
  ) : super();

  static ImportFormatGpx load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFormatGpx(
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

    return other is ImportFormatGpx;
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

    return fullString ?? 'ImportFormatGpx';
  }
}

@immutable
class ImportFormatTcx extends ImportFormat {
  const ImportFormatTcx(
  ) : super();

  static ImportFormatTcx load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFormatTcx(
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

    return other is ImportFormatTcx;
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

    return fullString ?? 'ImportFormatTcx';
  }
}

@immutable
class ImportFormatFit extends ImportFormat {
  const ImportFormatFit(
  ) : super();

  static ImportFormatFit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFormatFit(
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

    return other is ImportFormatFit;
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

    return fullString ?? 'ImportFormatFit';
  }
}

@immutable
class ImportFormatCsv extends ImportFormat {
  const ImportFormatCsv(
  ) : super();

  static ImportFormatCsv load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFormatCsv(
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

    return other is ImportFormatCsv;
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

    return fullString ?? 'ImportFormatCsv';
  }
}
