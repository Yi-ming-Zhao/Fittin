// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BackupContents {
  const BackupContents({
    required this.workouts,
    this.newestAt,
    required this.missing,
  });

  static BackupContents deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BackupContents(
      workouts: deserializer.deserializeUint32(),
      newestAt: TraitHelpers.deserializeOptionF64(deserializer),
      missing: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BackupContents bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BackupContents.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int workouts;
  final double? newestAt;
  final int missing;

  BackupContents copyWith({
    int? workouts,
    double? Function()? newestAt,
    int? missing,
  }) {
    return BackupContents(
      workouts: workouts ?? this.workouts,
      newestAt: newestAt == null ? this.newestAt : newestAt(),
      missing: missing ?? this.missing,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(workouts);
    TraitHelpers.serializeOptionF64(newestAt, serializer);
    serializer.serializeUint32(missing);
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

    return other is BackupContents &&
        workouts == other.workouts &&
        newestAt == other.newestAt &&
        missing == other.missing;
  }

  @override
  int get hashCode => Object.hash(
        workouts,
        newestAt,
        missing,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workouts: $workouts, '
          'newestAt: $newestAt, '
          'missing: $missing'
          ')';
      return true;
    }());

    return fullString ?? 'BackupContents';
  }
}
