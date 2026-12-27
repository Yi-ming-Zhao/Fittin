// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ImportNote {
  const ImportNote();

  void serialize(BinarySerializer serializer);

  static ImportNote deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ImportNoteIncomplete.load(deserializer);
      case 1: return ImportNoteLine.load(deserializer);
      case 2: return ImportNoteSomeHeartRates.load(deserializer);
      case 3: return ImportNoteSomeLaps.load(deserializer);
      case 4: return ImportNoteNoMovingTime.load(deserializer);
      default: throw Exception('Unknown variant index for ImportNote: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ImportNote bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportNote.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ImportNoteIncomplete extends ImportNote {
  const ImportNoteIncomplete(
  ) : super();

  static ImportNoteIncomplete load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteIncomplete(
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

    return other is ImportNoteIncomplete;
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

    return fullString ?? 'ImportNoteIncomplete';
  }
}

@immutable
class ImportNoteLine extends ImportNote {
  const ImportNoteLine({
    required this.line,
  }) : super();

  static ImportNoteLine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteLine(
      line: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int line;

  ImportNoteLine copyWith({
    int? line,
  }) {
    return ImportNoteLine(
      line: line ?? this.line,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeUint32(line);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ImportNoteLine
      && line == other.line;
  }

  @override
  int get hashCode => line.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'line: $line'
        ')';
      return true;
    }());

    return fullString ?? 'ImportNoteLine';
  }
}

@immutable
class ImportNoteSomeHeartRates extends ImportNote {
  const ImportNoteSomeHeartRates(
  ) : super();

  static ImportNoteSomeHeartRates load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteSomeHeartRates(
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

    return other is ImportNoteSomeHeartRates;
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

    return fullString ?? 'ImportNoteSomeHeartRates';
  }
}

@immutable
class ImportNoteSomeLaps extends ImportNote {
  const ImportNoteSomeLaps({
    required this.metric,
  }) : super();

  static ImportNoteSomeLaps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteSomeLaps(
      metric: CardioMetric.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioMetric metric;

  ImportNoteSomeLaps copyWith({
    CardioMetric? metric,
  }) {
    return ImportNoteSomeLaps(
      metric: metric ?? this.metric,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    metric.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ImportNoteSomeLaps
      && metric == other.metric;
  }

  @override
  int get hashCode => metric.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'metric: $metric'
        ')';
      return true;
    }());

    return fullString ?? 'ImportNoteSomeLaps';
  }
}

@immutable
class ImportNoteNoMovingTime extends ImportNote {
  const ImportNoteNoMovingTime(
  ) : super();

  static ImportNoteNoMovingTime load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteNoMovingTime(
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

    return other is ImportNoteNoMovingTime;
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

    return fullString ?? 'ImportNoteNoMovingTime';
  }
}
