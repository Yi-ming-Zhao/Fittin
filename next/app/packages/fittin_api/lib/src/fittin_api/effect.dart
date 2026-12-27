// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Effect {
  const Effect();

  void serialize(BinarySerializer serializer);

  static Effect deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return EffectWorking.load(deserializer);
      case 1:
        return EffectStage.load(deserializer);
      case 2:
        return EffectMax.load(deserializer);
      case 3:
        return EffectAsked.load(deserializer);
      case 4:
        return EffectWeekDone.load(deserializer);
      case 5:
        return EffectProgramDone.load(deserializer);
      default:
        throw Exception('Unknown variant index for Effect: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Effect bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Effect.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class EffectWorking extends Effect {
  const EffectWorking({
    required this.name,
    this.from,
    required this.to,
  }) : super();

  static EffectWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EffectWorking(
      name: deserializer.deserializeString(),
      from: TraitHelpers.deserializeOptionWeight(deserializer),
      to: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final Weight? from;
  final Weight to;

  EffectWorking copyWith({
    String? name,
    Weight? Function()? from,
    Weight? to,
  }) {
    return EffectWorking(
      name: name ?? this.name,
      from: from == null ? this.from : from(),
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(name);
    TraitHelpers.serializeOptionWeight(from, serializer);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EffectWorking && name == other.name && from == other.from && to == other.to;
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

    return fullString ?? 'EffectWorking';
  }
}

@immutable
class EffectStage extends Effect {
  const EffectStage({
    required this.name,
    required this.from,
    required this.to,
  }) : super();

  static EffectStage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EffectStage(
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

  EffectStage copyWith({
    String? name,
    String? from,
    String? to,
  }) {
    return EffectStage(
      name: name ?? this.name,
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(name);
    serializer.serializeString(from);
    serializer.serializeString(to);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EffectStage && name == other.name && from == other.from && to == other.to;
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

    return fullString ?? 'EffectStage';
  }
}

@immutable
class EffectMax extends Effect {
  const EffectMax({
    required this.name,
    required this.kind,
    this.from,
    required this.to,
  }) : super();

  static EffectMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EffectMax(
      name: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
      from: TraitHelpers.deserializeOptionWeight(deserializer),
      to: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final MaxKind kind;
  final Weight? from;
  final Weight to;

  EffectMax copyWith({
    String? name,
    MaxKind? kind,
    Weight? Function()? from,
    Weight? to,
  }) {
    return EffectMax(
      name: name ?? this.name,
      kind: kind ?? this.kind,
      from: from == null ? this.from : from(),
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(name);
    kind.serialize(serializer);
    TraitHelpers.serializeOptionWeight(from, serializer);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EffectMax &&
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

    return fullString ?? 'EffectMax';
  }
}

@immutable
class EffectAsked extends Effect {
  const EffectAsked({
    required this.value,
  }) : super();

  static EffectAsked load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EffectAsked(
      value: ProposalView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProposalView value;

  EffectAsked copyWith({
    ProposalView? value,
  }) {
    return EffectAsked(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EffectAsked && value == other.value;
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

    return fullString ?? 'EffectAsked';
  }
}

@immutable
class EffectWeekDone extends Effect {
  const EffectWeekDone() : super();

  static EffectWeekDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EffectWeekDone();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EffectWeekDone;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'EffectWeekDone';
  }
}

@immutable
class EffectProgramDone extends Effect {
  const EffectProgramDone() : super();

  static EffectProgramDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EffectProgramDone();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EffectProgramDone;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'EffectProgramDone';
  }
}
