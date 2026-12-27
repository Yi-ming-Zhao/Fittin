// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DayForm {
  const DayForm({
    required this.name,
    this.minutes,
    required this.slots,
  });

  static DayForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayForm(
      name: EditText.deserialize(deserializer),
      minutes: TraitHelpers.deserializeOptionU32(deserializer),
      slots: TraitHelpers.deserializeVectorSlotForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DayForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DayForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final EditText name;
  final int? minutes;
  final List<SlotForm> slots;

  DayForm copyWith({
    EditText? name,
    int? Function()? minutes,
    List<SlotForm>? slots,
  }) {
    return DayForm(
      name: name ?? this.name,
      minutes: minutes == null ? this.minutes : minutes(),
      slots: slots ?? this.slots,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    name.serialize(serializer);
    TraitHelpers.serializeOptionU32(minutes, serializer);
    TraitHelpers.serializeVectorSlotForm(slots, serializer);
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

    return other is DayForm &&
        name == other.name &&
        minutes == other.minutes &&
        listEquals(slots, other.slots);
  }

  @override
  int get hashCode => Object.hash(
        name,
        minutes,
        slots,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'minutes: $minutes, '
          'slots: $slots'
          ')';
      return true;
    }());

    return fullString ?? 'DayForm';
  }
}
