// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PeriodReview {
  const PeriodReview({
    required this.now,
    required this.before,
    required this.exercises,
  });

  static PeriodReview deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PeriodReview(
      now: PeriodWork.deserialize(deserializer),
      before: PeriodWork.deserialize(deserializer),
      exercises: TraitHelpers.deserializeVectorReviewedExercise(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PeriodReview bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PeriodReview.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final PeriodWork now;
  final PeriodWork before;
  final List<ReviewedExercise> exercises;

  PeriodReview copyWith({
    PeriodWork? now,
    PeriodWork? before,
    List<ReviewedExercise>? exercises,
  }) {
    return PeriodReview(
      now: now ?? this.now,
      before: before ?? this.before,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    now.serialize(serializer);
    before.serialize(serializer);
    TraitHelpers.serializeVectorReviewedExercise(exercises, serializer);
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

    return other is PeriodReview
      && now == other.now
      && before == other.before
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        now,
        before,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'now: $now, '
        'before: $before, '
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'PeriodReview';
  }
}
