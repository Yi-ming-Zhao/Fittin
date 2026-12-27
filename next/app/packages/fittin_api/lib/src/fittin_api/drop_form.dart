// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DropForm {
  const DropForm({
    required this.reps,
    required this.load,
  });

  static DropForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DropForm(
      reps: deserializer.deserializeUint32(),
      load: DropLoadForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DropForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DropForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int reps;
  final DropLoadForm load;

  DropForm copyWith({
    int? reps,
    DropLoadForm? load,
  }) {
    return DropForm(
      reps: reps ?? this.reps,
      load: load ?? this.load,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(reps);
    load.serialize(serializer);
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

    return other is DropForm
      && reps == other.reps
      && load == other.load;
  }

  @override
  int get hashCode => Object.hash(
        reps,
        load,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'reps: $reps, '
        'load: $load'
        ')';
      return true;
    }());

    return fullString ?? 'DropForm';
  }
}
