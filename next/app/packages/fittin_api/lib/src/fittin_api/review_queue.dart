// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ReviewQueue {
  const ReviewQueue({
    required this.sets,
    required this.all,
    required this.deviations,
    required this.notes,
  });

  static ReviewQueue deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReviewQueue(
      sets: TraitHelpers.deserializeVectorQueuedSet(deserializer),
      all: deserializer.deserializeUint32(),
      deviations: deserializer.deserializeUint32(),
      notes: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ReviewQueue bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReviewQueue.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<QueuedSet> sets;
  final int all;
  final int deviations;
  final int notes;

  ReviewQueue copyWith({
    List<QueuedSet>? sets,
    int? all,
    int? deviations,
    int? notes,
  }) {
    return ReviewQueue(
      sets: sets ?? this.sets,
      all: all ?? this.all,
      deviations: deviations ?? this.deviations,
      notes: notes ?? this.notes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorQueuedSet(sets, serializer);
    serializer.serializeUint32(all);
    serializer.serializeUint32(deviations);
    serializer.serializeUint32(notes);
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

    return other is ReviewQueue
      && listEquals(sets, other.sets)
      && all == other.all
      && deviations == other.deviations
      && notes == other.notes;
  }

  @override
  int get hashCode => Object.hash(
        sets,
        all,
        deviations,
        notes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'sets: $sets, '
        'all: $all, '
        'deviations: $deviations, '
        'notes: $notes'
        ')';
      return true;
    }());

    return fullString ?? 'ReviewQueue';
  }
}
