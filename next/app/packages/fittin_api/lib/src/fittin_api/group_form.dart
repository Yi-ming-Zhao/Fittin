// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class GroupForm {
  const GroupForm({
    required this.role,
    required this.sets,
    required this.untilRpe,
    required this.reps,
    this.rpe,
    required this.load,
    this.rated,
    required this.drops,
  });

  static GroupForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GroupForm(
      role: Role.deserialize(deserializer),
      sets: deserializer.deserializeUint32(),
      untilRpe: deserializer.deserializeBool(),
      reps: Reps.deserialize(deserializer),
      rpe: TraitHelpers.deserializeOptionF64(deserializer),
      load: LoadForm.deserialize(deserializer),
      rated: TraitHelpers.deserializeOptionRatedForm(deserializer),
      drops: TraitHelpers.deserializeVectorDropForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static GroupForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = GroupForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Role role;
  final int sets;
  final bool untilRpe;
  final Reps reps;
  final double? rpe;
  final LoadForm load;
  final RatedForm? rated;
  final List<DropForm> drops;

  GroupForm copyWith({
    Role? role,
    int? sets,
    bool? untilRpe,
    Reps? reps,
    double? Function()? rpe,
    LoadForm? load,
    RatedForm? Function()? rated,
    List<DropForm>? drops,
  }) {
    return GroupForm(
      role: role ?? this.role,
      sets: sets ?? this.sets,
      untilRpe: untilRpe ?? this.untilRpe,
      reps: reps ?? this.reps,
      rpe: rpe == null ? this.rpe : rpe(),
      load: load ?? this.load,
      rated: rated == null ? this.rated : rated(),
      drops: drops ?? this.drops,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    role.serialize(serializer);
    serializer.serializeUint32(sets);
    serializer.serializeBool(untilRpe);
    reps.serialize(serializer);
    TraitHelpers.serializeOptionF64(rpe, serializer);
    load.serialize(serializer);
    TraitHelpers.serializeOptionRatedForm(rated, serializer);
    TraitHelpers.serializeVectorDropForm(drops, serializer);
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

    return other is GroupForm
      && role == other.role
      && sets == other.sets
      && untilRpe == other.untilRpe
      && reps == other.reps
      && rpe == other.rpe
      && load == other.load
      && rated == other.rated
      && listEquals(drops, other.drops);
  }

  @override
  int get hashCode => Object.hash(
        role,
        sets,
        untilRpe,
        reps,
        rpe,
        load,
        rated,
        drops,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'role: $role, '
        'sets: $sets, '
        'untilRpe: $untilRpe, '
        'reps: $reps, '
        'rpe: $rpe, '
        'load: $load, '
        'rated: $rated, '
        'drops: $drops'
        ')';
      return true;
    }());

    return fullString ?? 'GroupForm';
  }
}
