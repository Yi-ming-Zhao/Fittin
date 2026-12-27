// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ConflictVersion {
  const ConflictVersion({
    required this.id,
    this.device,
    required this.thisDevice,
    this.at,
    required this.shows,
  });

  static ConflictVersion deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictVersion(
      id: deserializer.deserializeString(),
      device: TraitHelpers.deserializeOptionStr(deserializer),
      thisDevice: deserializer.deserializeBool(),
      at: TraitHelpers.deserializeOptionF64(deserializer),
      shows: ConflictShows.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ConflictVersion bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ConflictVersion.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String? device;
  final bool thisDevice;
  final double? at;
  final ConflictShows shows;

  ConflictVersion copyWith({
    String? id,
    String? Function()? device,
    bool? thisDevice,
    double? Function()? at,
    ConflictShows? shows,
  }) {
    return ConflictVersion(
      id: id ?? this.id,
      device: device == null ? this.device : device(),
      thisDevice: thisDevice ?? this.thisDevice,
      at: at == null ? this.at : at(),
      shows: shows ?? this.shows,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    TraitHelpers.serializeOptionStr(device, serializer);
    serializer.serializeBool(thisDevice);
    TraitHelpers.serializeOptionF64(at, serializer);
    shows.serialize(serializer);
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

    return other is ConflictVersion
      && id == other.id
      && device == other.device
      && thisDevice == other.thisDevice
      && at == other.at
      && shows == other.shows;
  }

  @override
  int get hashCode => Object.hash(
        id,
        device,
        thisDevice,
        at,
        shows,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'device: $device, '
        'thisDevice: $thisDevice, '
        'at: $at, '
        'shows: $shows'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictVersion';
  }
}
