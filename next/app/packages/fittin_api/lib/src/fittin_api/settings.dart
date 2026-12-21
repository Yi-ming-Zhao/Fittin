// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Settings {
  const Settings({
    required this.unit,
    required this.language,
    required this.formula,
    this.displayName,
  });

  static Settings deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Settings(
      unit: WeightUnit.deserialize(deserializer),
      language: deserializer.deserializeString(),
      formula: Formula.deserialize(deserializer),
      displayName: TraitHelpers.deserializeOptionStr(deserializer),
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
  final String language;
  final Formula formula;
  final String? displayName;

  Settings copyWith({
    WeightUnit? unit,
    String? language,
    Formula? formula,
    String? Function()? displayName,
  }) {
    return Settings(
      unit: unit ?? this.unit,
      language: language ?? this.language,
      formula: formula ?? this.formula,
      displayName: displayName == null ? this.displayName : displayName(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    unit.serialize(serializer);
    serializer.serializeString(language);
    formula.serialize(serializer);
    TraitHelpers.serializeOptionStr(displayName, serializer);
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
      && unit == other.unit
      && language == other.language
      && formula == other.formula
      && displayName == other.displayName;
  }

  @override
  int get hashCode => Object.hash(
        unit,
        language,
        formula,
        displayName,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit, '
        'language: $language, '
        'formula: $formula, '
        'displayName: $displayName'
        ')';
      return true;
    }());

    return fullString ?? 'Settings';
  }
}
