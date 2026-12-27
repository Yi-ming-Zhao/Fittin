// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class SavedProgram {
  const SavedProgram({
    required this.id,
    required this.version,
    required this.name,
    required this.copied,
  });

  static SavedProgram deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SavedProgram(
      id: deserializer.deserializeString(),
      version: deserializer.deserializeUint32(),
      name: deserializer.deserializeString(),
      copied: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static SavedProgram bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SavedProgram.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final int version;
  final String name;
  final bool copied;

  SavedProgram copyWith({
    String? id,
    int? version,
    String? name,
    bool? copied,
  }) {
    return SavedProgram(
      id: id ?? this.id,
      version: version ?? this.version,
      name: name ?? this.name,
      copied: copied ?? this.copied,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeUint32(version);
    serializer.serializeString(name);
    serializer.serializeBool(copied);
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

    return other is SavedProgram &&
        id == other.id &&
        version == other.version &&
        name == other.name &&
        copied == other.copied;
  }

  @override
  int get hashCode => Object.hash(
        id,
        version,
        name,
        copied,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'version: $version, '
          'name: $name, '
          'copied: $copied'
          ')';
      return true;
    }());

    return fullString ?? 'SavedProgram';
  }
}
