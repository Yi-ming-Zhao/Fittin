// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TrainingDays {
  const TrainingDays({
    required this.today,
    required this.days,
    required this.weeks,
    required this.planWeeks,
    required this.months,
  });

  static TrainingDays deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrainingDays(
      today: Date.deserialize(deserializer),
      days: TraitHelpers.deserializeVectorTrainedDay(deserializer),
      weeks: TraitHelpers.deserializeVectorTrainedWeek(deserializer),
      planWeeks: TraitHelpers.deserializeVectorTrainedWeek(deserializer),
      months: TraitHelpers.deserializeVectorMonthView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TrainingDays bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrainingDays.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date today;
  final List<TrainedDay> days;
  final List<TrainedWeek> weeks;
  final List<TrainedWeek> planWeeks;
  final List<MonthView> months;

  TrainingDays copyWith({
    Date? today,
    List<TrainedDay>? days,
    List<TrainedWeek>? weeks,
    List<TrainedWeek>? planWeeks,
    List<MonthView>? months,
  }) {
    return TrainingDays(
      today: today ?? this.today,
      days: days ?? this.days,
      weeks: weeks ?? this.weeks,
      planWeeks: planWeeks ?? this.planWeeks,
      months: months ?? this.months,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    today.serialize(serializer);
    TraitHelpers.serializeVectorTrainedDay(days, serializer);
    TraitHelpers.serializeVectorTrainedWeek(weeks, serializer);
    TraitHelpers.serializeVectorTrainedWeek(planWeeks, serializer);
    TraitHelpers.serializeVectorMonthView(months, serializer);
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

    return other is TrainingDays &&
        today == other.today &&
        listEquals(days, other.days) &&
        listEquals(weeks, other.weeks) &&
        listEquals(planWeeks, other.planWeeks) &&
        listEquals(months, other.months);
  }

  @override
  int get hashCode => Object.hash(
        today,
        days,
        weeks,
        planWeeks,
        months,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'today: $today, '
          'days: $days, '
          'weeks: $weeks, '
          'planWeeks: $planWeeks, '
          'months: $months'
          ')';
      return true;
    }());

    return fullString ?? 'TrainingDays';
  }
}
