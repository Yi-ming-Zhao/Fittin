// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class HistoryTable {
  const HistoryTable({
    required this.name,
    required this.content,
    required this.order,
    this.unit,
    required this.columns,
  });

  static HistoryTable deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = HistoryTable(
      name: deserializer.deserializeString(),
      content: TableContent.deserialize(deserializer),
      order: DateOrder.deserialize(deserializer),
      unit: TraitHelpers.deserializeOptionWeightUnit(deserializer),
      columns: TraitHelpers.deserializeVectorTableColumn(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static HistoryTable bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = HistoryTable.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final TableContent content;
  final DateOrder order;
  final WeightUnit? unit;
  final List<TableColumn> columns;

  HistoryTable copyWith({
    String? name,
    TableContent? content,
    DateOrder? order,
    WeightUnit? Function()? unit,
    List<TableColumn>? columns,
  }) {
    return HistoryTable(
      name: name ?? this.name,
      content: content ?? this.content,
      order: order ?? this.order,
      unit: unit == null ? this.unit : unit(),
      columns: columns ?? this.columns,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    content.serialize(serializer);
    order.serialize(serializer);
    TraitHelpers.serializeOptionWeightUnit(unit, serializer);
    TraitHelpers.serializeVectorTableColumn(columns, serializer);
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

    return other is HistoryTable
      && name == other.name
      && content == other.content
      && order == other.order
      && unit == other.unit
      && listEquals(columns, other.columns);
  }

  @override
  int get hashCode => Object.hash(
        name,
        content,
        order,
        unit,
        columns,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'content: $content, '
        'order: $order, '
        'unit: $unit, '
        'columns: $columns'
        ')';
      return true;
    }());

    return fullString ?? 'HistoryTable';
  }
}
