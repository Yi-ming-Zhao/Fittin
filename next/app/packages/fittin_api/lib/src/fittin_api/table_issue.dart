// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TableIssue {
  const TableIssue({
    required this.row,
    required this.cells,
    required this.problem,
  });

  static TableIssue deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableIssue(
      row: deserializer.deserializeUint32(),
      cells: TraitHelpers.deserializeVectorStr(deserializer),
      problem: TableProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TableIssue bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TableIssue.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int row;
  final List<String> cells;
  final TableProblem problem;

  TableIssue copyWith({
    int? row,
    List<String>? cells,
    TableProblem? problem,
  }) {
    return TableIssue(
      row: row ?? this.row,
      cells: cells ?? this.cells,
      problem: problem ?? this.problem,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(row);
    TraitHelpers.serializeVectorStr(cells, serializer);
    problem.serialize(serializer);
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

    return other is TableIssue
      && row == other.row
      && listEquals(cells, other.cells)
      && problem == other.problem;
  }

  @override
  int get hashCode => Object.hash(
        row,
        cells,
        problem,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'row: $row, '
        'cells: $cells, '
        'problem: $problem'
        ')';
      return true;
    }());

    return fullString ?? 'TableIssue';
  }
}
