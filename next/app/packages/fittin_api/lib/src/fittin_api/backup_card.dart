// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BackupCard {
  const BackupCard({
    required this.name,
    required this.at,
    required this.why,
    required this.schema,
    required this.bytes,
  });

  static BackupCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BackupCard(
      name: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      why: BackupWhy.deserialize(deserializer),
      schema: deserializer.deserializeUint32(),
      bytes: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BackupCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BackupCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final double at;
  final BackupWhy why;
  final int schema;
  final double bytes;

  BackupCard copyWith({
    String? name,
    double? at,
    BackupWhy? why,
    int? schema,
    double? bytes,
  }) {
    return BackupCard(
      name: name ?? this.name,
      at: at ?? this.at,
      why: why ?? this.why,
      schema: schema ?? this.schema,
      bytes: bytes ?? this.bytes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    serializer.serializeFloat64(at);
    why.serialize(serializer);
    serializer.serializeUint32(schema);
    serializer.serializeFloat64(bytes);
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

    return other is BackupCard &&
        name == other.name &&
        at == other.at &&
        why == other.why &&
        schema == other.schema &&
        bytes == other.bytes;
  }

  @override
  int get hashCode => Object.hash(
        name,
        at,
        why,
        schema,
        bytes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'at: $at, '
          'why: $why, '
          'schema: $schema, '
          'bytes: $bytes'
          ')';
      return true;
    }());

    return fullString ?? 'BackupCard';
  }
}
