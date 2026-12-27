// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FoundClip {
  const FoundClip({
    required this.found,
    this.clip,
  });

  static FoundClip deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FoundClip(
      found: ClipFound.deserialize(deserializer),
      clip: TraitHelpers.deserializeOptionSetClip(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FoundClip bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FoundClip.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ClipFound found;
  final SetClip? clip;

  FoundClip copyWith({
    ClipFound? found,
    SetClip? Function()? clip,
  }) {
    return FoundClip(
      found: found ?? this.found,
      clip: clip == null ? this.clip : clip(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    found.serialize(serializer);
    TraitHelpers.serializeOptionSetClip(clip, serializer);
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

    return other is FoundClip
      && found == other.found
      && clip == other.clip;
  }

  @override
  int get hashCode => Object.hash(
        found,
        clip,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'found: $found, '
        'clip: $clip'
        ')';
      return true;
    }());

    return fullString ?? 'FoundClip';
  }
}
