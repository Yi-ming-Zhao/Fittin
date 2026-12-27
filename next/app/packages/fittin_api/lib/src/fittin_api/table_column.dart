// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TableColumn {
  const TableColumn({
    required this.field,
    required this.column,
  });

  static TableColumn deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableColumn(
      field: TableField.deserialize(deserializer),
      column: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TableColumn bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TableColumn.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final TableField field;
  final int column;

  TableColumn copyWith({
    TableField? field,
    int? column,
  }) {
    return TableColumn(
      field: field ?? this.field,
      column: column ?? this.column,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    field.serialize(serializer);
    serializer.serializeUint32(column);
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

    return other is TableColumn
      && field == other.field
      && column == other.column;
  }

  @override
  int get hashCode => Object.hash(
        field,
        column,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'field: $field, '
        'column: $column'
        ')';
      return true;
    }());

    return fullString ?? 'TableColumn';
  }
}
