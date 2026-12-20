// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MaxView {
  const MaxView({
    required this.lift,
    required this.name,
    required this.kind,
    this.max,
  });

  static MaxView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MaxView(
      lift: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
      max: TraitHelpers.deserializeOptionWeight(deserializer),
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

  MaxView copyWith({
    String? lift,
    String? name,
    MaxKind? kind,
    Weight? Function()? max,
  }) {
    return MaxView(
      lift: lift ?? this.lift,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      max: max == null ? this.max : max(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(lift);
    serializer.serializeString(name);
    kind.serialize(serializer);
    TraitHelpers.serializeOptionWeight(max, serializer);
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

    return other is MaxView
      && lift == other.lift
      && name == other.name
      && kind == other.kind
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        name,
        kind,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lift: $lift, '
        'name: $name, '
        'kind: $kind, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'MaxView';
  }
}
