// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlanWeek {
  const PlanWeek({
    required this.number,
    required this.round,
    required this.kind,
  });

  static PlanWeek deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanWeek(
      number: deserializer.deserializeUint32(),
      round: deserializer.deserializeUint32(),
      kind: WeekKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlanWeek bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlanWeek.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int number;
  final int round;
  final WeekKind kind;

  PlanWeek copyWith({
    int? number,
    int? round,
    WeekKind? kind,
  }) {
    return PlanWeek(
      number: number ?? this.number,
      round: round ?? this.round,
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(number);
    serializer.serializeUint32(round);
    kind.serialize(serializer);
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

    return other is PlanWeek &&
        number == other.number &&
        round == other.round &&
        kind == other.kind;
  }

  @override
  int get hashCode => Object.hash(
        number,
        round,
        kind,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'number: $number, '
          'round: $round, '
          'kind: $kind'
          ')';
      return true;
    }());

    return fullString ?? 'PlanWeek';
  }
}
