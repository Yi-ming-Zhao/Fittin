// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WeekForm {
  const WeekForm({
    required this.name,
    required this.kind,
    required this.days,
  });

  static WeekForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeekForm(
      name: EditText.deserialize(deserializer),
      kind: WeekKind.deserialize(deserializer),
      days: TraitHelpers.deserializeVectorDayForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WeekForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WeekForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final EditText name;
  final WeekKind kind;
  final List<DayForm> days;

  WeekForm copyWith({
    EditText? name,
    WeekKind? kind,
    List<DayForm>? days,
  }) {
    return WeekForm(
      name: name ?? this.name,
      kind: kind ?? this.kind,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    name.serialize(serializer);
    kind.serialize(serializer);
    TraitHelpers.serializeVectorDayForm(days, serializer);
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

    return other is WeekForm &&
        name == other.name &&
        kind == other.kind &&
        listEquals(days, other.days);
  }

  @override
  int get hashCode => Object.hash(
        name,
        kind,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'kind: $kind, '
          'days: $days'
          ')';
      return true;
    }());

    return fullString ?? 'WeekForm';
  }
}
