// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ImportTable {
  const ImportTable({
    required this.headings,
    required this.lines,
    required this.columns,
  });

  static ImportTable deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportTable(
      headings: TraitHelpers.deserializeVectorStr(deserializer),
      lines: TraitHelpers.deserializeVectorVectorStr(deserializer),
      columns: ImportColumns.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ImportTable bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportTable.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<String> headings;
  final List<List<String>> lines;
  final ImportColumns columns;

  ImportTable copyWith({
    List<String>? headings,
    List<List<String>>? lines,
    ImportColumns? columns,
  }) {
    return ImportTable(
      headings: headings ?? this.headings,
      lines: lines ?? this.lines,
      columns: columns ?? this.columns,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorStr(headings, serializer);
    TraitHelpers.serializeVectorVectorStr(lines, serializer);
    columns.serialize(serializer);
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

    return other is ImportTable
      && listEquals(headings, other.headings)
      && listEquals(lines, other.lines)
      && columns == other.columns;
  }

  @override
  int get hashCode => Object.hash(
        headings,
        lines,
        columns,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'headings: $headings, '
        'lines: $lines, '
        'columns: $columns'
        ')';
      return true;
    }());

    return fullString ?? 'ImportTable';
  }
}
