// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlanTable {
  const PlanTable({
    required this.check,
    required this.days,
    required this.unknown,
  });

  static PlanTable deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanTable(
      check: TableCheck.deserialize(deserializer),
      days: TraitHelpers.deserializeVectorDayForm(deserializer),
      unknown: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlanTable bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlanTable.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final TableCheck check;
  final List<DayForm> days;
  final List<String> unknown;

  PlanTable copyWith({
    TableCheck? check,
    List<DayForm>? days,
    List<String>? unknown,
  }) {
    return PlanTable(
      check: check ?? this.check,
      days: days ?? this.days,
      unknown: unknown ?? this.unknown,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    check.serialize(serializer);
    TraitHelpers.serializeVectorDayForm(days, serializer);
    TraitHelpers.serializeVectorStr(unknown, serializer);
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

    return other is PlanTable
      && check == other.check
      && listEquals(days, other.days)
      && listEquals(unknown, other.unknown);
  }

  @override
  int get hashCode => Object.hash(
        check,
        days,
        unknown,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'check: $check, '
        'days: $days, '
        'unknown: $unknown'
        ')';
      return true;
    }());

    return fullString ?? 'PlanTable';
  }
}
