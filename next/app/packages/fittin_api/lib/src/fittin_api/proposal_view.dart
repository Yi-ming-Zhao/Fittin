// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProposalView {
  const ProposalView({
    required this.key,
    required this.lift,
    required this.kind,
    required this.add,
    this.from,
    this.to,
  });

  static ProposalView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProposalView(
      key: deserializer.deserializeString(),
      lift: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
      add: Weight.deserialize(deserializer),
      from: TraitHelpers.deserializeOptionWeight(deserializer),
      to: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProposalView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProposalView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String key;
  final String lift;
  final MaxKind kind;
  final Weight add;
  final Weight? from;
  final Weight? to;

  ProposalView copyWith({
    String? key,
    String? lift,
    MaxKind? kind,
    Weight? add,
    Weight? Function()? from,
    Weight? Function()? to,
  }) {
    return ProposalView(
      key: key ?? this.key,
      lift: lift ?? this.lift,
      kind: kind ?? this.kind,
      add: add ?? this.add,
      from: from == null ? this.from : from(),
      to: to == null ? this.to : to(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(key);
    serializer.serializeString(lift);
    kind.serialize(serializer);
    add.serialize(serializer);
    TraitHelpers.serializeOptionWeight(from, serializer);
    TraitHelpers.serializeOptionWeight(to, serializer);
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

    return other is ProposalView &&
        key == other.key &&
        lift == other.lift &&
        kind == other.kind &&
        add == other.add &&
        from == other.from &&
        to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        key,
        lift,
        kind,
        add,
        from,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'key: $key, '
          'lift: $lift, '
          'kind: $kind, '
          'add: $add, '
          'from: $from, '
          'to: $to'
          ')';
      return true;
    }());

    return fullString ?? 'ProposalView';
  }
}
