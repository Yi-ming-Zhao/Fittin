// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Settings {
  const Settings({
    required this.unit,
  });

  static Settings deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Settings(
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Settings bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Settings.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final WeightUnit unit;

  Settings copyWith({
    WeightUnit? unit,
  }) {
    return Settings(
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    unit.serialize(serializer);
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

    return other is Settings
      && unit == other.unit;
  }

  @override
  int get hashCode => unit.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'Settings';
  }
}
