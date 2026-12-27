// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TableCheck {
  const TableCheck({
    required this.name,
    required this.header,
    required this.columns,
    required this.issues,
    required this.issueCount,
  });

  static TableCheck deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableCheck(
      name: deserializer.deserializeString(),
      header: TraitHelpers.deserializeVectorStr(deserializer),
      columns: TraitHelpers.deserializeVectorTableColumn(deserializer),
      issues: TraitHelpers.deserializeVectorTableIssue(deserializer),
      issueCount: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TableCheck bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TableCheck.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final List<String> header;
  final List<TableColumn> columns;
  final List<TableIssue> issues;
  final int issueCount;

  TableCheck copyWith({
    String? name,
    List<String>? header,
    List<TableColumn>? columns,
    List<TableIssue>? issues,
    int? issueCount,
  }) {
    return TableCheck(
      name: name ?? this.name,
      header: header ?? this.header,
      columns: columns ?? this.columns,
      issues: issues ?? this.issues,
      issueCount: issueCount ?? this.issueCount,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    TraitHelpers.serializeVectorStr(header, serializer);
    TraitHelpers.serializeVectorTableColumn(columns, serializer);
    TraitHelpers.serializeVectorTableIssue(issues, serializer);
    serializer.serializeUint32(issueCount);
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

    return other is TableCheck
      && name == other.name
      && listEquals(header, other.header)
      && listEquals(columns, other.columns)
      && listEquals(issues, other.issues)
      && issueCount == other.issueCount;
  }

  @override
  int get hashCode => Object.hash(
        name,
        header,
        columns,
        issues,
        issueCount,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'header: $header, '
        'columns: $columns, '
        'issues: $issues, '
        'issueCount: $issueCount'
        ')';
      return true;
    }());

    return fullString ?? 'TableCheck';
  }
}
