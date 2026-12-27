// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Difference {
  const Difference();

  void serialize(BinarySerializer serializer);

  static Difference deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return DifferencePlace.load(deserializer);
      case 1:
        return DifferenceMax.load(deserializer);
      case 2:
        return DifferenceWorking.load(deserializer);
      case 3:
        return DifferenceStage.load(deserializer);
      case 4:
        return DifferenceAsked.load(deserializer);
      case 5:
        return DifferenceNotAsked.load(deserializer);
      default:
        throw Exception('Unknown variant index for Difference: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Difference bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Difference.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class DifferencePlace extends Difference {
  const DifferencePlace({
    required this.from,
    required this.to,
  }) : super();

  static DifferencePlace load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DifferencePlace(
      from: PlaceView.deserialize(deserializer),
      to: PlaceView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PlaceView from;
  final PlaceView to;

  DifferencePlace copyWith({
    PlaceView? from,
    PlaceView? to,
  }) {
    return DifferencePlace(
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    from.serialize(serializer);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DifferencePlace && from == other.from && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        from,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'from: $from, '
          'to: $to'
          ')';
      return true;
    }());

    return fullString ?? 'DifferencePlace';
  }
}

@immutable
class DifferenceMax extends Difference {
  const DifferenceMax({
    required this.name,
    required this.kind,
    this.from,
    this.to,
  }) : super();

  static DifferenceMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DifferenceMax(
      name: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
      from: TraitHelpers.deserializeOptionWeight(deserializer),
      to: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final MaxKind kind;
  final Weight? from;
  final Weight? to;

  DifferenceMax copyWith({
    String? name,
    MaxKind? kind,
    Weight? Function()? from,
    Weight? Function()? to,
  }) {
    return DifferenceMax(
      name: name ?? this.name,
      kind: kind ?? this.kind,
      from: from == null ? this.from : from(),
      to: to == null ? this.to : to(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(name);
    kind.serialize(serializer);
    TraitHelpers.serializeOptionWeight(from, serializer);
    TraitHelpers.serializeOptionWeight(to, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DifferenceMax &&
        name == other.name &&
        kind == other.kind &&
        from == other.from &&
        to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        name,
        kind,
        from,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'kind: $kind, '
          'from: $from, '
          'to: $to'
          ')';
      return true;
    }());

    return fullString ?? 'DifferenceMax';
  }
}

@immutable
class DifferenceWorking extends Difference {
  const DifferenceWorking({
    required this.name,
    this.from,
    this.to,
  }) : super();

  static DifferenceWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DifferenceWorking(
      name: deserializer.deserializeString(),
      from: TraitHelpers.deserializeOptionWeight(deserializer),
      to: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final Weight? from;
  final Weight? to;

  DifferenceWorking copyWith({
    String? name,
    Weight? Function()? from,
    Weight? Function()? to,
  }) {
    return DifferenceWorking(
      name: name ?? this.name,
      from: from == null ? this.from : from(),
      to: to == null ? this.to : to(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(name);
    TraitHelpers.serializeOptionWeight(from, serializer);
    TraitHelpers.serializeOptionWeight(to, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DifferenceWorking && name == other.name && from == other.from && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        name,
        from,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'from: $from, '
          'to: $to'
          ')';
      return true;
    }());

    return fullString ?? 'DifferenceWorking';
  }
}

@immutable
class DifferenceStage extends Difference {
  const DifferenceStage({
    required this.name,
    required this.from,
    required this.to,
  }) : super();

  static DifferenceStage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DifferenceStage(
      name: deserializer.deserializeString(),
      from: deserializer.deserializeString(),
      to: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final String from;
  final String to;

  DifferenceStage copyWith({
    String? name,
    String? from,
    String? to,
  }) {
    return DifferenceStage(
      name: name ?? this.name,
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(name);
    serializer.serializeString(from);
    serializer.serializeString(to);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DifferenceStage && name == other.name && from == other.from && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        name,
        from,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'from: $from, '
          'to: $to'
          ')';
      return true;
    }());

    return fullString ?? 'DifferenceStage';
  }
}

@immutable
class DifferenceAsked extends Difference {
  const DifferenceAsked({
    required this.value,
  }) : super();

  static DifferenceAsked load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DifferenceAsked(
      value: ProposalView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProposalView value;

  DifferenceAsked copyWith({
    ProposalView? value,
  }) {
    return DifferenceAsked(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DifferenceAsked && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'value: $value'
          ')';
      return true;
    }());

    return fullString ?? 'DifferenceAsked';
  }
}

@immutable
class DifferenceNotAsked extends Difference {
  const DifferenceNotAsked({
    required this.value,
  }) : super();

  static DifferenceNotAsked load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DifferenceNotAsked(
      value: ProposalView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProposalView value;

  DifferenceNotAsked copyWith({
    ProposalView? value,
  }) {
    return DifferenceNotAsked(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DifferenceNotAsked && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'value: $value'
          ')';
      return true;
    }());

    return fullString ?? 'DifferenceNotAsked';
  }
}
