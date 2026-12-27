// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TextRow {
  const TextRow({
    required this.cells,
  });

  static TextRow deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextRow(
      cells: TraitHelpers.deserializeVectorTextCell(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TextRow bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TextRow.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<TextCell> cells;

  TextRow copyWith({
    List<TextCell>? cells,
  }) {
    return TextRow(
      cells: cells ?? this.cells,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorTextCell(cells, serializer);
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

    return other is TextRow
      && listEquals(cells, other.cells);
  }

  @override
  int get hashCode => cells.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'cells: $cells'
        ')';
      return true;
    }());

    return fullString ?? 'TextRow';
  }
}
