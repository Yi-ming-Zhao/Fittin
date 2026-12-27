// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class HistoryPreview {
  const HistoryPreview({
    required this.tables,
    required this.added,
    required this.same,
    required this.kept,
    required this.unknown,
  });

  static HistoryPreview deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = HistoryPreview(
      tables: TraitHelpers.deserializeVectorTableCheck(deserializer),
      added: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
      same: deserializer.deserializeUint32(),
      kept: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
      unknown: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static HistoryPreview bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = HistoryPreview.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<TableCheck> tables;
  final List<WorkoutCard> added;
  final int same;
  final List<WorkoutCard> kept;
  final List<String> unknown;

  HistoryPreview copyWith({
    List<TableCheck>? tables,
    List<WorkoutCard>? added,
    int? same,
    List<WorkoutCard>? kept,
    List<String>? unknown,
  }) {
    return HistoryPreview(
      tables: tables ?? this.tables,
      added: added ?? this.added,
      same: same ?? this.same,
      kept: kept ?? this.kept,
      unknown: unknown ?? this.unknown,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorTableCheck(tables, serializer);
    TraitHelpers.serializeVectorWorkoutCard(added, serializer);
    serializer.serializeUint32(same);
    TraitHelpers.serializeVectorWorkoutCard(kept, serializer);
    TraitHelpers.serializeVectorStr(unknown, serializer);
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

    return other is HistoryPreview
      && listEquals(tables, other.tables)
      && listEquals(added, other.added)
      && same == other.same
      && listEquals(kept, other.kept)
      && listEquals(unknown, other.unknown);
  }

  @override
  int get hashCode => Object.hash(
        tables,
        added,
        same,
        kept,
        unknown,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'tables: $tables, '
        'added: $added, '
        'same: $same, '
        'kept: $kept, '
        'unknown: $unknown'
        ')';
      return true;
    }());

    return fullString ?? 'HistoryPreview';
  }
}
