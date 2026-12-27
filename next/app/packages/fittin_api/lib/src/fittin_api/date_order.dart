// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class DateOrder {
  const DateOrder();

  void serialize(BinarySerializer serializer);

  static DateOrder deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return DateOrderClear.load(deserializer);
      case 1: return DateOrderDayFirst.load(deserializer);
      case 2: return DateOrderMonthFirst.load(deserializer);
      default: throw Exception('Unknown variant index for DateOrder: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static DateOrder bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DateOrder.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class DateOrderClear extends DateOrder {
  const DateOrderClear(
  ) : super();

  static DateOrderClear load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DateOrderClear(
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

    return other is DateOrderClear;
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

    return fullString ?? 'DateOrderClear';
  }
}

@immutable
class DateOrderDayFirst extends DateOrder {
  const DateOrderDayFirst(
  ) : super();

  static DateOrderDayFirst load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DateOrderDayFirst(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DateOrderDayFirst;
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

    return fullString ?? 'DateOrderDayFirst';
  }
}

@immutable
class DateOrderMonthFirst extends DateOrder {
  const DateOrderMonthFirst(
  ) : super();

  static DateOrderMonthFirst load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DateOrderMonthFirst(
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

    return other is DateOrderMonthFirst;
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

    return fullString ?? 'DateOrderMonthFirst';
  }
}
