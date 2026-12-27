// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChatChart {
  const ChatChart({
    required this.id,
    required this.exercise,
    required this.weeks,
    required this.unit,
    required this.points,
    required this.lines,
    required this.now,
    required this.change,
  });

  static ChatChart deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatChart(
      id: deserializer.deserializeString(),
      exercise: ExerciseName.deserialize(deserializer),
      weeks: deserializer.deserializeUint32(),
      unit: WeightUnit.deserialize(deserializer),
      points: TraitHelpers.deserializeVectorChartPoint(deserializer),
      lines: TraitHelpers.deserializeVectorF64(deserializer),
      now: Weight.deserialize(deserializer),
      change: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChatChart bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatChart.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final ExerciseName exercise;
  final int weeks;
  final WeightUnit unit;
  final List<ChartPoint> points;
  final List<double> lines;
  final Weight now;
  final Weight change;

  ChatChart copyWith({
    String? id,
    ExerciseName? exercise,
    int? weeks,
    WeightUnit? unit,
    List<ChartPoint>? points,
    List<double>? lines,
    Weight? now,
    Weight? change,
  }) {
    return ChatChart(
      id: id ?? this.id,
      exercise: exercise ?? this.exercise,
      weeks: weeks ?? this.weeks,
      unit: unit ?? this.unit,
      points: points ?? this.points,
      lines: lines ?? this.lines,
      now: now ?? this.now,
      change: change ?? this.change,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    exercise.serialize(serializer);
    serializer.serializeUint32(weeks);
    unit.serialize(serializer);
    TraitHelpers.serializeVectorChartPoint(points, serializer);
    TraitHelpers.serializeVectorF64(lines, serializer);
    now.serialize(serializer);
    change.serialize(serializer);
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

    return other is ChatChart
      && id == other.id
      && exercise == other.exercise
      && weeks == other.weeks
      && unit == other.unit
      && listEquals(points, other.points)
      && listEquals(lines, other.lines)
      && now == other.now
      && change == other.change;
  }

  @override
  int get hashCode => Object.hash(
        id,
        exercise,
        weeks,
        unit,
        points,
        lines,
        now,
        change,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'exercise: $exercise, '
        'weeks: $weeks, '
        'unit: $unit, '
        'points: $points, '
        'lines: $lines, '
        'now: $now, '
        'change: $change'
        ')';
      return true;
    }());

    return fullString ?? 'ChatChart';
  }
}
