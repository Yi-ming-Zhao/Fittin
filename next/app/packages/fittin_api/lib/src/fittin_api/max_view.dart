// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MaxView {
  const MaxView({
    required this.lift,
    required this.name,
    required this.kind,
    this.max,
    required this.needed,
  });

  static MaxView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MaxView(
      lift: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
      max: TraitHelpers.deserializeOptionWeight(deserializer),
      needed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MaxView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MaxView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String lift;
  final String name;
  final MaxKind kind;
  final Weight? max;
  final bool needed;

  MaxView copyWith({
    String? lift,
    String? name,
    MaxKind? kind,
    Weight? Function()? max,
    bool? needed,
  }) {
    return MaxView(
      lift: lift ?? this.lift,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      max: max == null ? this.max : max(),
      needed: needed ?? this.needed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(lift);
    serializer.serializeString(name);
    kind.serialize(serializer);
    TraitHelpers.serializeOptionWeight(max, serializer);
    serializer.serializeBool(needed);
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

    return other is MaxView &&
        lift == other.lift &&
        name == other.name &&
        kind == other.kind &&
        max == other.max &&
        needed == other.needed;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        name,
        kind,
        max,
        needed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'name: $name, '
          'kind: $kind, '
          'max: $max, '
          'needed: $needed'
          ')';
      return true;
    }());

    return fullString ?? 'MaxView';
  }
}
