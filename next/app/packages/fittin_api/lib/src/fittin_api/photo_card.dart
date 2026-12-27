// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PhotoCard {
  const PhotoCard({
    required this.id,
    required this.at,
    required this.bytes,
    required this.digest,
    required this.width,
    required this.height,
    this.weight,
  });

  static PhotoCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PhotoCard(
      id: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      bytes: deserializer.deserializeFloat64(),
      digest: deserializer.deserializeString(),
      width: deserializer.deserializeUint32(),
      height: deserializer.deserializeUint32(),
      weight: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PhotoCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PhotoCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final double at;
  final double bytes;
  final String digest;
  final int width;
  final int height;
  final double? weight;

  PhotoCard copyWith({
    String? id,
    double? at,
    double? bytes,
    String? digest,
    int? width,
    int? height,
    double? Function()? weight,
  }) {
    return PhotoCard(
      id: id ?? this.id,
      at: at ?? this.at,
      bytes: bytes ?? this.bytes,
      digest: digest ?? this.digest,
      width: width ?? this.width,
      height: height ?? this.height,
      weight: weight == null ? this.weight : weight(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(bytes);
    serializer.serializeString(digest);
    serializer.serializeUint32(width);
    serializer.serializeUint32(height);
    TraitHelpers.serializeOptionF64(weight, serializer);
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

    return other is PhotoCard
      && id == other.id
      && at == other.at
      && bytes == other.bytes
      && digest == other.digest
      && width == other.width
      && height == other.height
      && weight == other.weight;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        bytes,
        digest,
        width,
        height,
        weight,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'bytes: $bytes, '
        'digest: $digest, '
        'width: $width, '
        'height: $height, '
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'PhotoCard';
  }
}
