// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseProgress {
  const ExerciseProgress({
    required this.lift,
    this.best,
    required this.records,
    required this.repMaxes,
    required this.formulas,
    required this.milestones,
    required this.history,
  });

  static ExerciseProgress deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProgress(
      lift: LiftProgress.deserialize(deserializer),
      best: TraitHelpers.deserializeOptionStrengthPoint(deserializer),
      records: TraitHelpers.deserializeVectorRepRecord(deserializer),
      repMaxes: TraitHelpers.deserializeVectorRepMax(deserializer),
      formulas: TraitHelpers.deserializeVectorFormulaEstimate(deserializer),
      milestones: TraitHelpers.deserializeVectorMilestone(deserializer),
      history: TraitHelpers.deserializeVectorExerciseDay(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseProgress bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseProgress.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final LiftProgress lift;
  final StrengthPoint? best;
  final List<RepRecord> records;
  final List<RepMax> repMaxes;
  final List<FormulaEstimate> formulas;
  final List<Milestone> milestones;
  final List<ExerciseDay> history;

  ExerciseProgress copyWith({
    LiftProgress? lift,
    StrengthPoint? Function()? best,
    List<RepRecord>? records,
    List<RepMax>? repMaxes,
    List<FormulaEstimate>? formulas,
    List<Milestone>? milestones,
    List<ExerciseDay>? history,
  }) {
    return ExerciseProgress(
      lift: lift ?? this.lift,
      best: best == null ? this.best : best(),
      records: records ?? this.records,
      repMaxes: repMaxes ?? this.repMaxes,
      formulas: formulas ?? this.formulas,
      milestones: milestones ?? this.milestones,
      history: history ?? this.history,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    lift.serialize(serializer);
    TraitHelpers.serializeOptionStrengthPoint(best, serializer);
    TraitHelpers.serializeVectorRepRecord(records, serializer);
    TraitHelpers.serializeVectorRepMax(repMaxes, serializer);
    TraitHelpers.serializeVectorFormulaEstimate(formulas, serializer);
    TraitHelpers.serializeVectorMilestone(milestones, serializer);
    TraitHelpers.serializeVectorExerciseDay(history, serializer);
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

    return other is ExerciseProgress &&
        lift == other.lift &&
        best == other.best &&
        listEquals(records, other.records) &&
        listEquals(repMaxes, other.repMaxes) &&
        listEquals(formulas, other.formulas) &&
        listEquals(milestones, other.milestones) &&
        listEquals(history, other.history);
  }

  @override
  int get hashCode => Object.hash(
        lift,
        best,
        records,
        repMaxes,
        formulas,
        milestones,
        history,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'best: $best, '
          'records: $records, '
          'repMaxes: $repMaxes, '
          'formulas: $formulas, '
          'milestones: $milestones, '
          'history: $history'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseProgress';
  }
}
