// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DayView {
  const DayView({
    required this.name,
    required this.minutes,
    required this.slots,
  });

  static DayView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayView(
      name: deserializer.deserializeString(),
      minutes: deserializer.deserializeUint32(),
      slots: TraitHelpers.deserializeVectorSlotView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DayView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DayView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final int minutes;
  final List<SlotView> slots;

  DayView copyWith({
    String? name,
    int? minutes,
    List<SlotView>? slots,
  }) {
    return DayView(
      name: name ?? this.name,
      minutes: minutes ?? this.minutes,
      slots: slots ?? this.slots,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    serializer.serializeUint32(minutes);
    TraitHelpers.serializeVectorSlotView(slots, serializer);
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

    return other is DayView &&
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

    return fullString ?? 'DayView';
  }
}
