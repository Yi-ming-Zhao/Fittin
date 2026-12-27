// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class YearPlan {
  const YearPlan({
    required this.today,
    required this.phases,
    required this.unreadable,
  });

  static YearPlan deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearPlan(
      today: Date.deserialize(deserializer),
      phases: TraitHelpers.deserializeVectorYearPhase(deserializer),
      unreadable: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static YearPlan bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = YearPlan.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date today;
  final List<YearPhase> phases;
  final bool unreadable;

  YearPlan copyWith({
    Date? today,
    List<YearPhase>? phases,
    bool? unreadable,
  }) {
    return YearPlan(
      today: today ?? this.today,
      phases: phases ?? this.phases,
      unreadable: unreadable ?? this.unreadable,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    today.serialize(serializer);
    TraitHelpers.serializeVectorYearPhase(phases, serializer);
    serializer.serializeBool(unreadable);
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

    return other is YearPlan
      && today == other.today
      && listEquals(phases, other.phases)
      && unreadable == other.unreadable;
  }

  @override
  int get hashCode => Object.hash(
        today,
        phases,
        unreadable,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'today: $today, '
        'phases: $phases, '
        'unreadable: $unreadable'
        ')';
      return true;
    }());

    return fullString ?? 'YearPlan';
  }
}
