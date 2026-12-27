// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardLine {
  const CardLine({
    required this.name,
    this.tier,
    required this.setsDone,
    required this.sets,
    this.best,
    this.e1rm,
  });

  static CardLine deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardLine(
      name: deserializer.deserializeString(),
      tier: TraitHelpers.deserializeOptionStr(deserializer),
      setsDone: deserializer.deserializeUint32(),
      sets: deserializer.deserializeUint32(),
      best: TraitHelpers.deserializeOptionDoneSet(deserializer),
      e1rm: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardLine bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardLine.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final String? tier;
  final int setsDone;
  final int sets;
  final DoneSet? best;
  final Weight? e1rm;

  CardLine copyWith({
    String? name,
    String? Function()? tier,
    int? setsDone,
    int? sets,
    DoneSet? Function()? best,
    Weight? Function()? e1rm,
  }) {
    return CardLine(
      name: name ?? this.name,
      tier: tier == null ? this.tier : tier(),
      setsDone: setsDone ?? this.setsDone,
      sets: sets ?? this.sets,
      best: best == null ? this.best : best(),
      e1rm: e1rm == null ? this.e1rm : e1rm(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    TraitHelpers.serializeOptionStr(tier, serializer);
    serializer.serializeUint32(setsDone);
    serializer.serializeUint32(sets);
    TraitHelpers.serializeOptionDoneSet(best, serializer);
    TraitHelpers.serializeOptionWeight(e1rm, serializer);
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

    return other is CardLine &&
        name == other.name &&
        tier == other.tier &&
        setsDone == other.setsDone &&
        sets == other.sets &&
        best == other.best &&
        e1rm == other.e1rm;
  }

  @override
  int get hashCode => Object.hash(
        name,
        tier,
        setsDone,
        sets,
        best,
        e1rm,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'tier: $tier, '
          'setsDone: $setsDone, '
          'sets: $sets, '
          'best: $best, '
          'e1rm: $e1rm'
          ')';
      return true;
    }());

    return fullString ?? 'CardLine';
  }
}
