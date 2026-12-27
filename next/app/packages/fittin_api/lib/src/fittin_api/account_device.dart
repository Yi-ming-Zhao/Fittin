// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AccountDevice {
  const AccountDevice({
    required this.id,
    required this.name,
    required this.syncedAt,
    required this.thisDevice,
  });

  static AccountDevice deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AccountDevice(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      syncedAt: deserializer.deserializeFloat64(),
      thisDevice: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AccountDevice bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AccountDevice.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final double syncedAt;
  final bool thisDevice;

  AccountDevice copyWith({
    String? id,
    String? name,
    double? syncedAt,
    bool? thisDevice,
  }) {
    return AccountDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      syncedAt: syncedAt ?? this.syncedAt,
      thisDevice: thisDevice ?? this.thisDevice,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeFloat64(syncedAt);
    serializer.serializeBool(thisDevice);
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

    return other is AccountDevice
      && id == other.id
      && name == other.name
      && syncedAt == other.syncedAt
      && thisDevice == other.thisDevice;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        syncedAt,
        thisDevice,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'syncedAt: $syncedAt, '
        'thisDevice: $thisDevice'
        ')';
      return true;
    }());

    return fullString ?? 'AccountDevice';
  }
}
