// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TrackView {
  const TrackView({
    required this.id,
    required this.name,
    required this.start,
    required this.stages,
  });

  static TrackView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackView(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      start: TrackStart.deserialize(deserializer),
      stages: TraitHelpers.deserializeVectorStageView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TrackView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrackView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final TrackStart start;
  final List<StageView> stages;

  TrackView copyWith({
    String? id,
    String? name,
    TrackStart? start,
    List<StageView>? stages,
  }) {
    return TrackView(
      id: id ?? this.id,
      name: name ?? this.name,
      start: start ?? this.start,
      stages: stages ?? this.stages,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    start.serialize(serializer);
    TraitHelpers.serializeVectorStageView(stages, serializer);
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

    return other is TrackView
      && id == other.id
      && name == other.name
      && start == other.start
      && listEquals(stages, other.stages);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        start,
        stages,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'start: $start, '
        'stages: $stages'
        ')';
      return true;
    }());

    return fullString ?? 'TrackView';
  }
}
