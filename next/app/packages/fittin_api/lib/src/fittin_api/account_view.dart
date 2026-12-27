// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AccountView {
  const AccountView({
    this.owner,
    this.syncedAt,
    required this.waitingWorkouts,
    required this.waitingChanges,
    required this.refused,
    required this.unread,
    required this.needsUpdate,
    required this.conflicts,
    required this.devices,
  });

  static AccountView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AccountView(
      owner: TraitHelpers.deserializeOptionAccountOwner(deserializer),
      syncedAt: TraitHelpers.deserializeOptionF64(deserializer),
      waitingWorkouts: deserializer.deserializeUint32(),
      waitingChanges: deserializer.deserializeUint32(),
      refused: deserializer.deserializeUint32(),
      unread: deserializer.deserializeUint32(),
      needsUpdate: deserializer.deserializeBool(),
      conflicts: deserializer.deserializeUint32(),
      devices: TraitHelpers.deserializeVectorAccountDevice(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AccountView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AccountView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final AccountOwner? owner;
  final double? syncedAt;
  final int waitingWorkouts;
  final int waitingChanges;
  final int refused;
  final int unread;
  final bool needsUpdate;
  final int conflicts;
  final List<AccountDevice> devices;

  AccountView copyWith({
    AccountOwner? Function()? owner,
    double? Function()? syncedAt,
    int? waitingWorkouts,
    int? waitingChanges,
    int? refused,
    int? unread,
    bool? needsUpdate,
    int? conflicts,
    List<AccountDevice>? devices,
  }) {
    return AccountView(
      owner: owner == null ? this.owner : owner(),
      syncedAt: syncedAt == null ? this.syncedAt : syncedAt(),
      waitingWorkouts: waitingWorkouts ?? this.waitingWorkouts,
      waitingChanges: waitingChanges ?? this.waitingChanges,
      refused: refused ?? this.refused,
      unread: unread ?? this.unread,
      needsUpdate: needsUpdate ?? this.needsUpdate,
      conflicts: conflicts ?? this.conflicts,
      devices: devices ?? this.devices,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionAccountOwner(owner, serializer);
    TraitHelpers.serializeOptionF64(syncedAt, serializer);
    serializer.serializeUint32(waitingWorkouts);
    serializer.serializeUint32(waitingChanges);
    serializer.serializeUint32(refused);
    serializer.serializeUint32(unread);
    serializer.serializeBool(needsUpdate);
    serializer.serializeUint32(conflicts);
    TraitHelpers.serializeVectorAccountDevice(devices, serializer);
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

    return other is AccountView
      && owner == other.owner
      && syncedAt == other.syncedAt
      && waitingWorkouts == other.waitingWorkouts
      && waitingChanges == other.waitingChanges
      && refused == other.refused
      && unread == other.unread
      && needsUpdate == other.needsUpdate
      && conflicts == other.conflicts
      && listEquals(devices, other.devices);
  }

  @override
  int get hashCode => Object.hash(
        owner,
        syncedAt,
        waitingWorkouts,
        waitingChanges,
        refused,
        unread,
        needsUpdate,
        conflicts,
        devices,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'owner: $owner, '
        'syncedAt: $syncedAt, '
        'waitingWorkouts: $waitingWorkouts, '
        'waitingChanges: $waitingChanges, '
        'refused: $refused, '
        'unread: $unread, '
        'needsUpdate: $needsUpdate, '
        'conflicts: $conflicts, '
        'devices: $devices'
        ')';
      return true;
    }());

    return fullString ?? 'AccountView';
  }
}
