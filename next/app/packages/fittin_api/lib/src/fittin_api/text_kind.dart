// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TextKind {
  const TextKind();

  void serialize(BinarySerializer serializer);

  static TextKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TextKindParagraph.load(deserializer);
      case 1: return TextKindHeading.load(deserializer);
      case 2: return TextKindItem.load(deserializer);
      case 3: return TextKindMore.load(deserializer);
      case 4: return TextKindCode.load(deserializer);
      case 5: return TextKindRule.load(deserializer);
      case 6: return TextKindTable.load(deserializer);
      default: throw Exception('Unknown variant index for TextKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TextKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TextKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TextKindParagraph extends TextKind {
  const TextKindParagraph(
  ) : super();

  static TextKindParagraph load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindParagraph(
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

    return other is TextKindParagraph;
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

    return fullString ?? 'TextKindParagraph';
  }
}

@immutable
class TextKindHeading extends TextKind {
  const TextKindHeading({
    required this.level,
  }) : super();

  static TextKindHeading load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindHeading(
      level: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int level;

  TextKindHeading copyWith({
    int? level,
  }) {
    return TextKindHeading(
      level: level ?? this.level,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeUint32(level);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextKindHeading
      && level == other.level;
  }

  @override
  int get hashCode => level.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'level: $level'
        ')';
      return true;
    }());

    return fullString ?? 'TextKindHeading';
  }
}

@immutable
class TextKindItem extends TextKind {
  const TextKindItem({
    required this.depth,
    this.number,
  }) : super();

  static TextKindItem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindItem(
      depth: deserializer.deserializeUint32(),
      number: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int depth;
  final int? number;

  TextKindItem copyWith({
    int? depth,
    int? Function()? number,
  }) {
    return TextKindItem(
      depth: depth ?? this.depth,
      number: number == null ? this.number : number(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeUint32(depth);
    TraitHelpers.serializeOptionU32(number, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextKindItem
      && depth == other.depth
      && number == other.number;
  }

  @override
  int get hashCode => Object.hash(
        depth,
        number,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'depth: $depth, '
        'number: $number'
        ')';
      return true;
    }());

    return fullString ?? 'TextKindItem';
  }
}

@immutable
class TextKindMore extends TextKind {
  const TextKindMore({
    required this.depth,
  }) : super();

  static TextKindMore load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindMore(
      depth: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int depth;

  TextKindMore copyWith({
    int? depth,
  }) {
    return TextKindMore(
      depth: depth ?? this.depth,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeUint32(depth);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextKindMore
      && depth == other.depth;
  }

  @override
  int get hashCode => depth.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'depth: $depth'
        ')';
      return true;
    }());

    return fullString ?? 'TextKindMore';
  }
}

@immutable
class TextKindCode extends TextKind {
  const TextKindCode(
  ) : super();

  static TextKindCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindCode(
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

    return other is TextKindCode;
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

    return fullString ?? 'TextKindCode';
  }
}

@immutable
class TextKindRule extends TextKind {
  const TextKindRule(
  ) : super();

  static TextKindRule load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindRule(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextKindRule;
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

    return fullString ?? 'TextKindRule';
  }
}

@immutable
class TextKindTable extends TextKind {
  const TextKindTable({
    required this.rows,
  }) : super();

  static TextKindTable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextKindTable(
      rows: TraitHelpers.deserializeVectorTextRow(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<TextRow> rows;

  TextKindTable copyWith({
    List<TextRow>? rows,
  }) {
    return TextKindTable(
      rows: rows ?? this.rows,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    TraitHelpers.serializeVectorTextRow(rows, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextKindTable
      && listEquals(rows, other.rows);
  }

  @override
  int get hashCode => rows.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'rows: $rows'
        ')';
      return true;
    }());

    return fullString ?? 'TextKindTable';
  }
}
