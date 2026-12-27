// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ImportColumns {
  const ImportColumns({
    required this.columns,
    required this.seconds,
  });

  static ImportColumns deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportColumns(
      columns: TraitHelpers.deserializeVectorImportColumn(deserializer),
      seconds: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ImportColumns bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportColumns.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<ImportColumn> columns;
  final bool seconds;

  ImportColumns copyWith({
    List<ImportColumn>? columns,
    bool? seconds,
  }) {
    return ImportColumns(
      columns: columns ?? this.columns,
      seconds: seconds ?? this.seconds,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorImportColumn(columns, serializer);
    serializer.serializeBool(seconds);
    serializer.decreaseContainerDepth();
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ImportColumns
      && listEquals(columns, other.columns)
      && seconds == other.seconds;
  }

  @override
  int get hashCode => Object.hash(
        columns,
        seconds,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'columns: $columns, '
        'seconds: $seconds'
        ')';
      return true;
    }());

    return fullString ?? 'ImportColumns';
  }
}
