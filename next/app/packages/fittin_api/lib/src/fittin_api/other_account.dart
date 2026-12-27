// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class OtherAccount {
  const OtherAccount({
    required this.email,
    required this.workouts,
    required this.waitingWorkouts,
    required this.waitingChanges,
  });

  static OtherAccount deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = OtherAccount(
      email: deserializer.deserializeString(),
      workouts: deserializer.deserializeUint32(),
      waitingWorkouts: deserializer.deserializeUint32(),
      waitingChanges: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static OtherAccount bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = OtherAccount.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String email;
  final int workouts;
  final int waitingWorkouts;
  final int waitingChanges;

  OtherAccount copyWith({
    String? email,
    int? workouts,
    int? waitingWorkouts,
    int? waitingChanges,
  }) {
    return OtherAccount(
      email: email ?? this.email,
      workouts: workouts ?? this.workouts,
      waitingWorkouts: waitingWorkouts ?? this.waitingWorkouts,
      waitingChanges: waitingChanges ?? this.waitingChanges,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(email);
    serializer.serializeUint32(workouts);
    serializer.serializeUint32(waitingWorkouts);
    serializer.serializeUint32(waitingChanges);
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

    return other is OtherAccount
      && email == other.email
      && workouts == other.workouts
      && waitingWorkouts == other.waitingWorkouts
      && waitingChanges == other.waitingChanges;
  }

  @override
  int get hashCode => Object.hash(
        email,
        workouts,
        waitingWorkouts,
        waitingChanges,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'email: $email, '
        'workouts: $workouts, '
        'waitingWorkouts: $waitingWorkouts, '
        'waitingChanges: $waitingChanges'
        ')';
      return true;
    }());

    return fullString ?? 'OtherAccount';
  }
}
