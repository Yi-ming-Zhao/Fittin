// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class PlanLoad {
  const PlanLoad();

  void serialize(BinarySerializer serializer);

  static PlanLoad deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return PlanLoadOpen.load(deserializer);
      case 1:
        return PlanLoadFixed.load(deserializer);
      case 2:
        return PlanLoadOfMax.load(deserializer);
      case 3:
        return PlanLoadOfTopSet.load(deserializer);
      case 4:
        return PlanLoadOfWorking.load(deserializer);
      default:
        throw Exception('Unknown variant index for PlanLoad: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static PlanLoad bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlanLoad.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class PlanLoadOpen extends PlanLoad {
  const PlanLoadOpen() : super();

  static PlanLoadOpen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanLoadOpen();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PlanLoadOpen;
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

    return fullString ?? 'PlanLoadOpen';
  }
}

@immutable
class PlanLoadFixed extends PlanLoad {
  const PlanLoadFixed({
    required this.weight,
  }) : super();

  static PlanLoadFixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanLoadFixed(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  PlanLoadFixed copyWith({
    Weight? weight,
  }) {
    return PlanLoadFixed(
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PlanLoadFixed && weight == other.weight;
  }

  @override
  int get hashCode => weight.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight'
          ')';
      return true;
    }());

    return fullString ?? 'PlanLoadFixed';
  }
}

@immutable
class PlanLoadOfMax extends PlanLoad {
  const PlanLoadOfMax({
    required this.share,
    required this.lift,
    required this.kind,
  }) : super();

  static PlanLoadOfMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanLoadOfMax(
      share: deserializer.deserializeFloat64(),
      lift: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final String lift;
  final MaxKind kind;

  PlanLoadOfMax copyWith({
    double? share,
    String? lift,
    MaxKind? kind,
  }) {
    return PlanLoadOfMax(
      share: share ?? this.share,
      lift: lift ?? this.lift,
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeFloat64(share);
    serializer.serializeString(lift);
    kind.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PlanLoadOfMax &&
        share == other.share &&
        lift == other.lift &&
        kind == other.kind;
  }

  @override
  int get hashCode => Object.hash(
        share,
        lift,
        kind,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'share: $share, '
          'lift: $lift, '
          'kind: $kind'
          ')';
      return true;
    }());

    return fullString ?? 'PlanLoadOfMax';
  }
}

@immutable
class PlanLoadOfTopSet extends PlanLoad {
  const PlanLoadOfTopSet({
    required this.share,
  }) : super();

  static PlanLoadOfTopSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanLoadOfTopSet(
      share: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;

  PlanLoadOfTopSet copyWith({
    double? share,
  }) {
    return PlanLoadOfTopSet(
      share: share ?? this.share,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeFloat64(share);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PlanLoadOfTopSet && share == other.share;
  }

  @override
  int get hashCode => share.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'share: $share'
          ')';
      return true;
    }());

    return fullString ?? 'PlanLoadOfTopSet';
  }
}

@immutable
class PlanLoadOfWorking extends PlanLoad {
  const PlanLoadOfWorking({
    required this.share,
  }) : super();

  static PlanLoadOfWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlanLoadOfWorking(
      share: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;

  PlanLoadOfWorking copyWith({
    double? share,
  }) {
    return PlanLoadOfWorking(
      share: share ?? this.share,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeFloat64(share);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PlanLoadOfWorking && share == other.share;
  }

  @override
  int get hashCode => share.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'share: $share'
          ')';
      return true;
    }());

    return fullString ?? 'PlanLoadOfWorking';
  }
}
