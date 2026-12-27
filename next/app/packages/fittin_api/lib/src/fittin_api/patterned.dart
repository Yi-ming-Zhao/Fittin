// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Patterned {
  const Patterned({
    required this.slot,
    this.track,
  });

  static Patterned deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Patterned(
      slot: SlotForm.deserialize(deserializer),
      track: TraitHelpers.deserializeOptionTrackForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Patterned bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Patterned.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final SlotForm slot;
  final TrackForm? track;

  Patterned copyWith({
    SlotForm? slot,
    TrackForm? Function()? track,
  }) {
    return Patterned(
      slot: slot ?? this.slot,
      track: track == null ? this.track : track(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    slot.serialize(serializer);
    TraitHelpers.serializeOptionTrackForm(track, serializer);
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

    return other is Patterned
      && slot == other.slot
      && track == other.track;
  }

  @override
  int get hashCode => Object.hash(
        slot,
        track,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'slot: $slot, '
        'track: $track'
        ')';
      return true;
    }());

    return fullString ?? 'Patterned';
  }
}
