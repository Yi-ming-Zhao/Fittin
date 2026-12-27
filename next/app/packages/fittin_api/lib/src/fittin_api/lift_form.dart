// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class LiftForm {
  const LiftForm({
    required this.id,
    required this.name,
    required this.max,
  });

  static LiftForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftForm(
      id: deserializer.deserializeString(),
      name: EditText.deserialize(deserializer),
      max: LiftMaxForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static LiftForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LiftForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final EditText name;
  final LiftMaxForm max;

  LiftForm copyWith({
    String? id,
    EditText? name,
    LiftMaxForm? max,
  }) {
    return LiftForm(
      id: id ?? this.id,
      name: name ?? this.name,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    name.serialize(serializer);
    max.serialize(serializer);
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

    return other is LiftForm
      && id == other.id
      && name == other.name
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'LiftForm';
  }
}
