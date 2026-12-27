// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Settings {
  const Settings({
    required this.unit,
    required this.language,
    required this.formula,
    this.displayName,
    this.logging,
    required this.restSound,
    required this.restVibration,
    this.palette,
    this.glass,
    required this.palettes,
  });

  static Settings deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Settings(
      unit: WeightUnit.deserialize(deserializer),
      language: deserializer.deserializeString(),
      formula: Formula.deserialize(deserializer),
      displayName: TraitHelpers.deserializeOptionStr(deserializer),
      logging: TraitHelpers.deserializeOptionLoggingMode(deserializer),
      restSound: deserializer.deserializeBool(),
      restVibration: deserializer.deserializeBool(),
      palette: TraitHelpers.deserializeOptionStr(deserializer),
      glass: TraitHelpers.deserializeOptionF64(deserializer),
      palettes: TraitHelpers.deserializeVectorPalette(deserializer),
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
  final LoggingMode? logging;
  final bool restSound;
  final bool restVibration;
  final String? palette;
  final double? glass;
  final List<Palette> palettes;

  Settings copyWith({
    WeightUnit? unit,
    String? language,
    Formula? formula,
    String? Function()? displayName,
    LoggingMode? Function()? logging,
    bool? restSound,
    bool? restVibration,
    String? Function()? palette,
    double? Function()? glass,
    List<Palette>? palettes,
  }) {
    return Settings(
      unit: unit ?? this.unit,
      language: language ?? this.language,
      formula: formula ?? this.formula,
      displayName: displayName == null ? this.displayName : displayName(),
      logging: logging == null ? this.logging : logging(),
      restSound: restSound ?? this.restSound,
      restVibration: restVibration ?? this.restVibration,
      palette: palette == null ? this.palette : palette(),
      glass: glass == null ? this.glass : glass(),
      palettes: palettes ?? this.palettes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    unit.serialize(serializer);
    serializer.serializeString(language);
    formula.serialize(serializer);
    TraitHelpers.serializeOptionStr(displayName, serializer);
    TraitHelpers.serializeOptionLoggingMode(logging, serializer);
    serializer.serializeBool(restSound);
    serializer.serializeBool(restVibration);
    TraitHelpers.serializeOptionStr(palette, serializer);
    TraitHelpers.serializeOptionF64(glass, serializer);
    TraitHelpers.serializeVectorPalette(palettes, serializer);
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

    return other is Settings &&
        unit == other.unit &&
        language == other.language &&
        formula == other.formula &&
        displayName == other.displayName &&
        logging == other.logging &&
        restSound == other.restSound &&
        restVibration == other.restVibration &&
        palette == other.palette &&
        glass == other.glass &&
        listEquals(palettes, other.palettes);
  }

  @override
  int get hashCode => Object.hash(
        unit,
        language,
        formula,
        displayName,
        logging,
        restSound,
        restVibration,
        palette,
        glass,
        palettes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'unit: $unit, '
          'language: $language, '
          'formula: $formula, '
          'displayName: $displayName, '
          'logging: $logging, '
          'restSound: $restSound, '
          'restVibration: $restVibration, '
          'palette: $palette, '
          'glass: $glass, '
          'palettes: $palettes'
          ')';
      return true;
    }());

    return fullString ?? 'Settings';
  }
}
