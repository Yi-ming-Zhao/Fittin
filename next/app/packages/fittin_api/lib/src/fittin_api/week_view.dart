// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WeekView {
  const WeekView({
    required this.name,
    required this.kind,
    required this.days,
  });

  static WeekView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeekView(
      name: deserializer.deserializeString(),
      kind: WeekKind.deserialize(deserializer),
      days: TraitHelpers.deserializeVectorDayView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WeekView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WeekView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final WeekKind kind;
  final List<DayView> days;

  WeekView copyWith({
    String? name,
    WeekKind? kind,
    List<DayView>? days,
  }) {
    return WeekView(
      name: name ?? this.name,
      kind: kind ?? this.kind,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    kind.serialize(serializer);
    TraitHelpers.serializeVectorDayView(days, serializer);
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

    return other is WeekView &&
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

    return fullString ?? 'WeekView';
  }
}
