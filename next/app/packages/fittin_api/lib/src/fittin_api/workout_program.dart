// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WorkoutProgram {
  const WorkoutProgram({
    required this.name,
    required this.version,
  });

  static WorkoutProgram deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WorkoutProgram(
      name: deserializer.deserializeString(),
      version: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WorkoutProgram bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WorkoutProgram.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final int version;

  WorkoutProgram copyWith({
    String? name,
    int? version,
  }) {
    return WorkoutProgram(
      name: name ?? this.name,
      version: version ?? this.version,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    serializer.serializeUint32(version);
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

    return other is WorkoutProgram
      && name == other.name
      && version == other.version;
  }

  @override
  int get hashCode => Object.hash(
        name,
        version,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'version: $version'
        ')';
      return true;
    }());

    return fullString ?? 'WorkoutProgram';
  }
}
