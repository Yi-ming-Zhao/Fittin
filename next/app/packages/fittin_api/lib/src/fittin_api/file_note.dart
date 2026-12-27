// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class FileNote {
  const FileNote();

  void serialize(BinarySerializer serializer);

  static FileNote deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return FileNoteIncomplete.load(deserializer);
      case 1: return FileNoteLine.load(deserializer);
      case 2: return FileNoteSomeHeartRates.load(deserializer);
      case 3: return FileNoteSomeLaps.load(deserializer);
      case 4: return FileNoteNoMovingTime.load(deserializer);
      default: throw Exception('Unknown variant index for FileNote: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static FileNote bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FileNote.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class FileNoteIncomplete extends FileNote {
  const FileNoteIncomplete(
  ) : super();

  static FileNoteIncomplete load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileNoteIncomplete(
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

    return other is FileNoteIncomplete;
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

    return fullString ?? 'FileNoteIncomplete';
  }
}

@immutable
class FileNoteLine extends FileNote {
  const FileNoteLine({
    required this.line,
  }) : super();

  static FileNoteLine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileNoteLine(
      line: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int line;

  FileNoteLine copyWith({
    int? line,
  }) {
    return FileNoteLine(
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

    return other is FileNoteLine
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

    return fullString ?? 'FileNoteLine';
  }
}

@immutable
class FileNoteSomeHeartRates extends FileNote {
  const FileNoteSomeHeartRates(
  ) : super();

  static FileNoteSomeHeartRates load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileNoteSomeHeartRates(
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

    return other is FileNoteSomeHeartRates;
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

    return fullString ?? 'FileNoteSomeHeartRates';
  }
}

@immutable
class FileNoteSomeLaps extends FileNote {
  const FileNoteSomeLaps({
    required this.metric,
  }) : super();

  static FileNoteSomeLaps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileNoteSomeLaps(
      metric: CardioMetric.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioMetric metric;

  FileNoteSomeLaps copyWith({
    CardioMetric? metric,
  }) {
    return FileNoteSomeLaps(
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

    return other is FileNoteSomeLaps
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

    return fullString ?? 'FileNoteSomeLaps';
  }
}

@immutable
class FileNoteNoMovingTime extends FileNote {
  const FileNoteNoMovingTime(
  ) : super();

  static FileNoteNoMovingTime load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileNoteNoMovingTime(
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

    return other is FileNoteNoMovingTime;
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

    return fullString ?? 'FileNoteNoMovingTime';
  }
}
