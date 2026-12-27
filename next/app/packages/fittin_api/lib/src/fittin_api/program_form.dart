// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramForm {
  const ProgramForm({
    required this.id,
    required this.version,
    required this.language,
    required this.name,
    required this.description,
    required this.repeats,
    required this.lifts,
    required this.tracks,
    required this.blocks,
  });

  static ProgramForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramForm(
      id: deserializer.deserializeString(),
      version: deserializer.deserializeUint32(),
      language: deserializer.deserializeString(),
      name: EditText.deserialize(deserializer),
      description: EditText.deserialize(deserializer),
      repeats: deserializer.deserializeBool(),
      lifts: TraitHelpers.deserializeVectorLiftForm(deserializer),
      tracks: TraitHelpers.deserializeVectorTrackForm(deserializer),
      blocks: TraitHelpers.deserializeVectorBlockForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final int version;
  final String language;
  final EditText name;
  final EditText description;
  final bool repeats;
  final List<LiftForm> lifts;
  final List<TrackForm> tracks;
  final List<BlockForm> blocks;

  ProgramForm copyWith({
    String? id,
    int? version,
    String? language,
    EditText? name,
    EditText? description,
    bool? repeats,
    List<LiftForm>? lifts,
    List<TrackForm>? tracks,
    List<BlockForm>? blocks,
  }) {
    return ProgramForm(
      id: id ?? this.id,
      version: version ?? this.version,
      language: language ?? this.language,
      name: name ?? this.name,
      description: description ?? this.description,
      repeats: repeats ?? this.repeats,
      lifts: lifts ?? this.lifts,
      tracks: tracks ?? this.tracks,
      blocks: blocks ?? this.blocks,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeUint32(version);
    serializer.serializeString(language);
    name.serialize(serializer);
    description.serialize(serializer);
    serializer.serializeBool(repeats);
    TraitHelpers.serializeVectorLiftForm(lifts, serializer);
    TraitHelpers.serializeVectorTrackForm(tracks, serializer);
    TraitHelpers.serializeVectorBlockForm(blocks, serializer);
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

    return other is ProgramForm &&
        id == other.id &&
        version == other.version &&
        language == other.language &&
        name == other.name &&
        description == other.description &&
        repeats == other.repeats &&
        listEquals(lifts, other.lifts) &&
        listEquals(tracks, other.tracks) &&
        listEquals(blocks, other.blocks);
  }

  @override
  int get hashCode => Object.hash(
        id,
        version,
        language,
        name,
        description,
        repeats,
        lifts,
        tracks,
        blocks,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'version: $version, '
          'language: $language, '
          'name: $name, '
          'description: $description, '
          'repeats: $repeats, '
          'lifts: $lifts, '
          'tracks: $tracks, '
          'blocks: $blocks'
          ')';
      return true;
    }());

    return fullString ?? 'ProgramForm';
  }
}
