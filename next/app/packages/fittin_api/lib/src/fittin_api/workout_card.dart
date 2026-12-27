// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WorkoutCard {
  const WorkoutCard({
    required this.id,
    required this.status,
    required this.startedAt,
    this.finishedAt,
    this.discardedAt,
    required this.title,
    required this.lines,
    required this.totals,
    this.rest,
  });

  static WorkoutCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WorkoutCard(
      id: deserializer.deserializeString(),
      status: Status.deserialize(deserializer),
      startedAt: deserializer.deserializeFloat64(),
      finishedAt: TraitHelpers.deserializeOptionF64(deserializer),
      discardedAt: TraitHelpers.deserializeOptionF64(deserializer),
      title: deserializer.deserializeString(),
      lines: TraitHelpers.deserializeVectorCardLine(deserializer),
      totals: Totals.deserialize(deserializer),
      rest: TraitHelpers.deserializeOptionRestView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WorkoutCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WorkoutCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final Status status;
  final double startedAt;
  final double? finishedAt;
  final double? discardedAt;
  final String title;
  final List<CardLine> lines;
  final Totals totals;
  final RestView? rest;

  WorkoutCard copyWith({
    String? id,
    Status? status,
    double? startedAt,
    double? Function()? finishedAt,
    double? Function()? discardedAt,
    String? title,
    List<CardLine>? lines,
    Totals? totals,
    RestView? Function()? rest,
  }) {
    return WorkoutCard(
      id: id ?? this.id,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt == null ? this.finishedAt : finishedAt(),
      discardedAt: discardedAt == null ? this.discardedAt : discardedAt(),
      title: title ?? this.title,
      lines: lines ?? this.lines,
      totals: totals ?? this.totals,
      rest: rest == null ? this.rest : rest(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    status.serialize(serializer);
    serializer.serializeFloat64(startedAt);
    TraitHelpers.serializeOptionF64(finishedAt, serializer);
    TraitHelpers.serializeOptionF64(discardedAt, serializer);
    serializer.serializeString(title);
    TraitHelpers.serializeVectorCardLine(lines, serializer);
    totals.serialize(serializer);
    TraitHelpers.serializeOptionRestView(rest, serializer);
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

    return other is WorkoutCard &&
        id == other.id &&
        status == other.status &&
        startedAt == other.startedAt &&
        finishedAt == other.finishedAt &&
        discardedAt == other.discardedAt &&
        title == other.title &&
        listEquals(lines, other.lines) &&
        totals == other.totals &&
        rest == other.rest;
  }

  @override
  int get hashCode => Object.hash(
        id,
        status,
        startedAt,
        finishedAt,
        discardedAt,
        title,
        lines,
        totals,
        rest,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'status: $status, '
          'startedAt: $startedAt, '
          'finishedAt: $finishedAt, '
          'discardedAt: $discardedAt, '
          'title: $title, '
          'lines: $lines, '
          'totals: $totals, '
          'rest: $rest'
          ')';
      return true;
    }());

    return fullString ?? 'WorkoutCard';
  }
}
