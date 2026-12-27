// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TableProblem {
  const TableProblem();

  void serialize(BinarySerializer serializer);

  static TableProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TableProblemColumn.load(deserializer);
      case 1: return TableProblemValue.load(deserializer);
      case 2: return TableProblemUnit.load(deserializer);
      case 3: return TableProblemOtherWorkout.load(deserializer);
      case 4: return TableProblemSameSet.load(deserializer);
      case 5: return TableProblemTooMany.load(deserializer);
      case 6: return TableProblemUnclosed.load(deserializer);
      default: throw Exception('Unknown variant index for TableProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TableProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TableProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TableProblemColumn extends TableProblem {
  const TableProblemColumn({
    required this.field,
  }) : super();

  static TableProblemColumn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemColumn(
      field: TableField.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final TableField field;

  TableProblemColumn copyWith({
    TableField? field,
  }) {
    return TableProblemColumn(
      field: field ?? this.field,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    field.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TableProblemColumn
      && field == other.field;
  }

  @override
  int get hashCode => field.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'field: $field'
        ')';
      return true;
    }());

    return fullString ?? 'TableProblemColumn';
  }
}

@immutable
class TableProblemValue extends TableProblem {
  const TableProblemValue({
    required this.field,
  }) : super();

  static TableProblemValue load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemValue(
      field: TableField.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final TableField field;

  TableProblemValue copyWith({
    TableField? field,
  }) {
    return TableProblemValue(
      field: field ?? this.field,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    field.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TableProblemValue
      && field == other.field;
  }

  @override
  int get hashCode => field.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'field: $field'
        ')';
      return true;
    }());

    return fullString ?? 'TableProblemValue';
  }
}

@immutable
class TableProblemUnit extends TableProblem {
  const TableProblemUnit(
  ) : super();

  static TableProblemUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemUnit(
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

    return other is TableProblemUnit;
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

    return fullString ?? 'TableProblemUnit';
  }
}

@immutable
class TableProblemOtherWorkout extends TableProblem {
  const TableProblemOtherWorkout(
  ) : super();

  static TableProblemOtherWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemOtherWorkout(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TableProblemOtherWorkout;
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

    return fullString ?? 'TableProblemOtherWorkout';
  }
}

@immutable
class TableProblemSameSet extends TableProblem {
  const TableProblemSameSet(
  ) : super();

  static TableProblemSameSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemSameSet(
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

    return other is TableProblemSameSet;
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

    return fullString ?? 'TableProblemSameSet';
  }
}

@immutable
class TableProblemTooMany extends TableProblem {
  const TableProblemTooMany(
  ) : super();

  static TableProblemTooMany load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemTooMany(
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

    return other is TableProblemTooMany;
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

    return fullString ?? 'TableProblemTooMany';
  }
}

@immutable
class TableProblemUnclosed extends TableProblem {
  const TableProblemUnclosed(
  ) : super();

  static TableProblemUnclosed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableProblemUnclosed(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TableProblemUnclosed;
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

    return fullString ?? 'TableProblemUnclosed';
  }
}
