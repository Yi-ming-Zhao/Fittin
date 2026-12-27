// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Conflict {
  const Conflict({
    required this.id,
    required this.about,
    required this.versions,
    required this.both,
  });

  static Conflict deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Conflict(
      id: deserializer.deserializeString(),
      about: ConflictAbout.deserialize(deserializer),
      versions: TraitHelpers.deserializeVectorConflictVersion(deserializer),
      both: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Conflict bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Conflict.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final ConflictAbout about;
  final List<ConflictVersion> versions;
  final bool both;

  Conflict copyWith({
    String? id,
    ConflictAbout? about,
    List<ConflictVersion>? versions,
    bool? both,
  }) {
    return Conflict(
      id: id ?? this.id,
      about: about ?? this.about,
      versions: versions ?? this.versions,
      both: both ?? this.both,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    about.serialize(serializer);
    TraitHelpers.serializeVectorConflictVersion(versions, serializer);
    serializer.serializeBool(both);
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

    return other is Conflict
      && id == other.id
      && about == other.about
      && listEquals(versions, other.versions)
      && both == other.both;
  }

  @override
  int get hashCode => Object.hash(
        id,
        about,
        versions,
        both,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'about: $about, '
        'versions: $versions, '
        'both: $both'
        ')';
      return true;
    }());

    return fullString ?? 'Conflict';
  }
}
