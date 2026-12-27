// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TrackForm {
  const TrackForm({
    required this.id,
    required this.start,
    required this.stages,
  });

  static TrackForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackForm(
      id: deserializer.deserializeString(),
      start: StartForm.deserialize(deserializer),
      stages: TraitHelpers.deserializeVectorStageForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TrackForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrackForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final StartForm start;
  final List<StageForm> stages;

  TrackForm copyWith({
    String? id,
    StartForm? start,
    List<StageForm>? stages,
  }) {
    return TrackForm(
      id: id ?? this.id,
      start: start ?? this.start,
      stages: stages ?? this.stages,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    start.serialize(serializer);
    TraitHelpers.serializeVectorStageForm(stages, serializer);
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

    return other is TrackForm &&
        id == other.id &&
        start == other.start &&
        listEquals(stages, other.stages);
  }

  @override
  int get hashCode => Object.hash(
        id,
        start,
        stages,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'start: $start, '
          'stages: $stages'
          ')';
      return true;
    }());

    return fullString ?? 'TrackForm';
  }
}
