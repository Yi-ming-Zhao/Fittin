// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlannedSet {
  const PlannedSet({
    required this.role,
    required this.reps,
    this.rpe,
    required this.optional,
    required this.target,
  });

  static PlannedSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlannedSet(
      role: Role.deserialize(deserializer),
      reps: Reps.deserialize(deserializer),
      rpe: TraitHelpers.deserializeOptionF64(deserializer),
      optional: deserializer.deserializeBool(),
      target: Target.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlannedSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlannedSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Role role;
  final Reps reps;
  final double? rpe;
  final bool optional;
  final Target target;

  PlannedSet copyWith({
    Role? role,
    Reps? reps,
    double? Function()? rpe,
    bool? optional,
    Target? target,
  }) {
    return PlannedSet(
      role: role ?? this.role,
      reps: reps ?? this.reps,
      rpe: rpe == null ? this.rpe : rpe(),
      optional: optional ?? this.optional,
      target: target ?? this.target,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    role.serialize(serializer);
    reps.serialize(serializer);
    TraitHelpers.serializeOptionF64(rpe, serializer);
    serializer.serializeBool(optional);
    target.serialize(serializer);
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

    return other is PlannedSet &&
        role == other.role &&
        reps == other.reps &&
        rpe == other.rpe &&
        optional == other.optional &&
        target == other.target;
  }

  @override
  int get hashCode => Object.hash(
        role,
        reps,
        rpe,
        optional,
        target,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'role: $role, '
          'reps: $reps, '
          'rpe: $rpe, '
          'optional: $optional, '
          'target: $target'
          ')';
      return true;
    }());

    return fullString ?? 'PlannedSet';
  }
}
