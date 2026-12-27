// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TableContent {
  const TableContent();

  void serialize(BinarySerializer serializer);

  static TableContent deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TableContentText.load(deserializer);
      case 1: return TableContentCells.load(deserializer);
      default: throw Exception('Unknown variant index for TableContent: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TableContent bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TableContent.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TableContentText extends TableContent {
  const TableContentText({
    required this.text,
  }) : super();

  static TableContentText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableContentText(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  TableContentText copyWith({
    String? text,
  }) {
    return TableContentText(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TableContentText
      && text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'TableContentText';
  }
}

@immutable
class TableContentCells extends TableContent {
  const TableContentCells({
    required this.rows,
    required this.from1904,
  }) : super();

  static TableContentCells load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableContentCells(
      rows: TraitHelpers.deserializeVectorVectorStr(deserializer),
      from1904: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<List<String>> rows;
  final bool from1904;

  TableContentCells copyWith({
    List<List<String>>? rows,
    bool? from1904,
  }) {
    return TableContentCells(
      rows: rows ?? this.rows,
      from1904: from1904 ?? this.from1904,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    TraitHelpers.serializeVectorVectorStr(rows, serializer);
    serializer.serializeBool(from1904);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TableContentCells
      && listEquals(rows, other.rows)
      && from1904 == other.from1904;
  }

  @override
  int get hashCode => Object.hash(
        rows,
        from1904,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'rows: $rows, '
        'from1904: $from1904'
        ')';
      return true;
    }());

    return fullString ?? 'TableContentCells';
  }
}
