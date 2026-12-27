// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class GymForm {
  const GymForm({
    required this.name,
    required this.collarEach,
    required this.bars,
    this.mainBar,
    required this.plates,
    required this.dumbbells,
    required this.kettlebells,
  });

  static GymForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymForm(
      name: deserializer.deserializeString(),
      collarEach: Weight.deserialize(deserializer),
      bars: TraitHelpers.deserializeVectorBarForm(deserializer),
      mainBar: TraitHelpers.deserializeOptionStr(deserializer),
      plates: TraitHelpers.deserializeVectorPlatePairs(deserializer),
      dumbbells: TraitHelpers.deserializeVectorWeightRow(deserializer),
      kettlebells: TraitHelpers.deserializeVectorWeightRow(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static GymForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = GymForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final Weight collarEach;
  final List<BarForm> bars;
  final String? mainBar;
  final List<PlatePairs> plates;
  final List<WeightRow> dumbbells;
  final List<WeightRow> kettlebells;

  GymForm copyWith({
    String? name,
    Weight? collarEach,
    List<BarForm>? bars,
    String? Function()? mainBar,
    List<PlatePairs>? plates,
    List<WeightRow>? dumbbells,
    List<WeightRow>? kettlebells,
  }) {
    return GymForm(
      name: name ?? this.name,
      collarEach: collarEach ?? this.collarEach,
      bars: bars ?? this.bars,
      mainBar: mainBar == null ? this.mainBar : mainBar(),
      plates: plates ?? this.plates,
      dumbbells: dumbbells ?? this.dumbbells,
      kettlebells: kettlebells ?? this.kettlebells,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    collarEach.serialize(serializer);
    TraitHelpers.serializeVectorBarForm(bars, serializer);
    TraitHelpers.serializeOptionStr(mainBar, serializer);
    TraitHelpers.serializeVectorPlatePairs(plates, serializer);
    TraitHelpers.serializeVectorWeightRow(dumbbells, serializer);
    TraitHelpers.serializeVectorWeightRow(kettlebells, serializer);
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

    return other is GymForm &&
        name == other.name &&
        collarEach == other.collarEach &&
        listEquals(bars, other.bars) &&
        mainBar == other.mainBar &&
        listEquals(plates, other.plates) &&
        listEquals(dumbbells, other.dumbbells) &&
        listEquals(kettlebells, other.kettlebells);
  }

  @override
  int get hashCode => Object.hash(
        name,
        collarEach,
        bars,
        mainBar,
        plates,
        dumbbells,
        kettlebells,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'collarEach: $collarEach, '
          'bars: $bars, '
          'mainBar: $mainBar, '
          'plates: $plates, '
          'dumbbells: $dumbbells, '
          'kettlebells: $kettlebells'
          ')';
      return true;
    }());

    return fullString ?? 'GymForm';
  }
}
