// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class QueuedSet {
  const QueuedSet({
    required this.key,
    required this.workout,
    required this.at,
    required this.exercise,
    required this.number,
    this.planned,
    this.done,
    required this.observed,
    required this.note,
    required this.deviates,
    required this.timed,
  });

  static QueuedSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = QueuedSet(
      key: deserializer.deserializeString(),
      workout: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      exercise: ExerciseName.deserialize(deserializer),
      number: deserializer.deserializeUint32(),
      planned: TraitHelpers.deserializeOptionPlannedAim(deserializer),
      done: TraitHelpers.deserializeOptionDoneSet(deserializer),
      observed: Observed.deserialize(deserializer),
      note: deserializer.deserializeString(),
      deviates: deserializer.deserializeBool(),
      timed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static QueuedSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = QueuedSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String key;
  final String workout;
  final double at;
  final ExerciseName exercise;
  final int number;
  final PlannedAim? planned;
  final DoneSet? done;
  final Observed observed;
  final String note;
  final bool deviates;
  final bool timed;

  QueuedSet copyWith({
    String? key,
    String? workout,
    double? at,
    ExerciseName? exercise,
    int? number,
    PlannedAim? Function()? planned,
    DoneSet? Function()? done,
    Observed? observed,
    String? note,
    bool? deviates,
    bool? timed,
  }) {
    return QueuedSet(
      key: key ?? this.key,
      workout: workout ?? this.workout,
      at: at ?? this.at,
      exercise: exercise ?? this.exercise,
      number: number ?? this.number,
      planned: planned == null ? this.planned : planned(),
      done: done == null ? this.done : done(),
      observed: observed ?? this.observed,
      note: note ?? this.note,
      deviates: deviates ?? this.deviates,
      timed: timed ?? this.timed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(key);
    serializer.serializeString(workout);
    serializer.serializeFloat64(at);
    exercise.serialize(serializer);
    serializer.serializeUint32(number);
    TraitHelpers.serializeOptionPlannedAim(planned, serializer);
    TraitHelpers.serializeOptionDoneSet(done, serializer);
    observed.serialize(serializer);
    serializer.serializeString(note);
    serializer.serializeBool(deviates);
    serializer.serializeBool(timed);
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

    return other is QueuedSet
      && key == other.key
      && workout == other.workout
      && at == other.at
      && exercise == other.exercise
      && number == other.number
      && planned == other.planned
      && done == other.done
      && observed == other.observed
      && note == other.note
      && deviates == other.deviates
      && timed == other.timed;
  }

  @override
  int get hashCode => Object.hash(
        key,
        workout,
        at,
        exercise,
        number,
        planned,
        done,
        observed,
        note,
        deviates,
        timed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'key: $key, '
        'workout: $workout, '
        'at: $at, '
        'exercise: $exercise, '
        'number: $number, '
        'planned: $planned, '
        'done: $done, '
        'observed: $observed, '
        'note: $note, '
        'deviates: $deviates, '
        'timed: $timed'
        ')';
      return true;
    }());

    return fullString ?? 'QueuedSet';
  }
}
