// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class QueueFilter {
  const QueueFilter();

  void serialize(BinarySerializer serializer);

  static QueueFilter deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return QueueFilterAll.load(deserializer);
      case 1: return QueueFilterDeviations.load(deserializer);
      case 2: return QueueFilterNotes.load(deserializer);
      default: throw Exception('Unknown variant index for QueueFilter: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static QueueFilter bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = QueueFilter.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class QueueFilterAll extends QueueFilter {
  const QueueFilterAll(
  ) : super();

  static QueueFilterAll load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = QueueFilterAll(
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

    return other is QueueFilterAll;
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

    return fullString ?? 'QueueFilterAll';
  }
}

@immutable
class QueueFilterDeviations extends QueueFilter {
  const QueueFilterDeviations(
  ) : super();

  static QueueFilterDeviations load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = QueueFilterDeviations(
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

    return other is QueueFilterDeviations;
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

    return fullString ?? 'QueueFilterDeviations';
  }
}

@immutable
class QueueFilterNotes extends QueueFilter {
  const QueueFilterNotes(
  ) : super();

  static QueueFilterNotes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = QueueFilterNotes(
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

    return other is QueueFilterNotes;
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

    return fullString ?? 'QueueFilterNotes';
  }
}
