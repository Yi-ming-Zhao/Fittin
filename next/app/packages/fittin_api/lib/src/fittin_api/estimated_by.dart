// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class EstimatedBy {
  const EstimatedBy();

  void serialize(BinarySerializer serializer);

  static EstimatedBy deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return EstimatedBySingle.load(deserializer);
      case 1:
        return EstimatedByChart.load(deserializer);
      case 2:
        return EstimatedByFormula.load(deserializer);
      default:
        throw Exception('Unknown variant index for EstimatedBy: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static EstimatedBy bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = EstimatedBy.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class EstimatedBySingle extends EstimatedBy {
  const EstimatedBySingle() : super();

  static EstimatedBySingle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EstimatedBySingle();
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

    return other is EstimatedBySingle;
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

    return fullString ?? 'EstimatedBySingle';
  }
}

@immutable
class EstimatedByChart extends EstimatedBy {
  const EstimatedByChart({
    required this.reps,
    required this.rpe,
    required this.share,
  }) : super();

  static EstimatedByChart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EstimatedByChart(
      reps: deserializer.deserializeUint32(),
      rpe: deserializer.deserializeFloat64(),
      share: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int reps;
  final double rpe;
  final double share;

  EstimatedByChart copyWith({
    int? reps,
    double? rpe,
    double? share,
  }) {
    return EstimatedByChart(
      reps: reps ?? this.reps,
      rpe: rpe ?? this.rpe,
      share: share ?? this.share,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeUint32(reps);
    serializer.serializeFloat64(rpe);
    serializer.serializeFloat64(share);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EstimatedByChart &&
        reps == other.reps &&
        rpe == other.rpe &&
        share == other.share;
  }

  @override
  int get hashCode => Object.hash(
        reps,
        rpe,
        share,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'reps: $reps, '
          'rpe: $rpe, '
          'share: $share'
          ')';
      return true;
    }());

    return fullString ?? 'EstimatedByChart';
  }
}

@immutable
class EstimatedByFormula extends EstimatedBy {
  const EstimatedByFormula({
    required this.formula,
    required this.reps,
  }) : super();

  static EstimatedByFormula load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EstimatedByFormula(
      formula: Formula.deserialize(deserializer),
      reps: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Formula formula;
  final int reps;

  EstimatedByFormula copyWith({
    Formula? formula,
    int? reps,
  }) {
    return EstimatedByFormula(
      formula: formula ?? this.formula,
      reps: reps ?? this.reps,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    formula.serialize(serializer);
    serializer.serializeUint32(reps);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is EstimatedByFormula && formula == other.formula && reps == other.reps;
  }

  @override
  int get hashCode => Object.hash(
        formula,
        reps,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'formula: $formula, '
          'reps: $reps'
          ')';
      return true;
    }());

    return fullString ?? 'EstimatedByFormula';
  }
}
