// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class GymView {
  const GymView({
    required this.id,
    required this.active,
    required this.saved,
    required this.form,
  });

  static GymView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymView(
      id: deserializer.deserializeString(),
      active: deserializer.deserializeBool(),
      saved: deserializer.deserializeBool(),
      form: GymForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static GymView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = GymView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final bool active;
  final bool saved;
  final GymForm form;

  GymView copyWith({
    String? id,
    bool? active,
    bool? saved,
    GymForm? form,
  }) {
    return GymView(
      id: id ?? this.id,
      active: active ?? this.active,
      saved: saved ?? this.saved,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeBool(active);
    serializer.serializeBool(saved);
    form.serialize(serializer);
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

    return other is GymView &&
        id == other.id &&
        active == other.active &&
        saved == other.saved &&
        form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        active,
        saved,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'active: $active, '
          'saved: $saved, '
          'form: $form'
          ')';
      return true;
    }());

    return fullString ?? 'GymView';
  }
}
