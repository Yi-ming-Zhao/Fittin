// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Action {
  const Action();

  void serialize(BinarySerializer serializer);

  static Action deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ActionAdd.load(deserializer);
      case 1:
        return ActionSubtract.load(deserializer);
      case 2:
        return ActionScale.load(deserializer);
      case 3:
        return ActionTakeLifted.load(deserializer);
      case 4:
        return ActionGoToStage.load(deserializer);
      case 5:
        return ActionRaiseMax.load(deserializer);
      default:
        throw Exception('Unknown variant index for Action: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Action bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Action.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ActionAdd extends Action {
  const ActionAdd({
    required this.weight,
  }) : super();

  static ActionAdd load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionAdd(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  ActionAdd copyWith({
    Weight? weight,
  }) {
    return ActionAdd(
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionAdd && weight == other.weight;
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

    return fullString ?? 'ActionAdd';
  }
}

@immutable
class ActionSubtract extends Action {
  const ActionSubtract({
    required this.weight,
  }) : super();

  static ActionSubtract load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionSubtract(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  ActionSubtract copyWith({
    Weight? weight,
  }) {
    return ActionSubtract(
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

    return other is ActionSubtract && weight == other.weight;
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

    return fullString ?? 'ActionSubtract';
  }
}

@immutable
class ActionScale extends Action {
  const ActionScale({
    required this.share,
  }) : super();

  static ActionScale load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionScale(
      share: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;

  ActionScale copyWith({
    double? share,
  }) {
    return ActionScale(
      share: share ?? this.share,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeFloat64(share);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionScale && share == other.share;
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

    return fullString ?? 'ActionScale';
  }
}

@immutable
class ActionTakeLifted extends Action {
  const ActionTakeLifted({
    required this.share,
  }) : super();

  static ActionTakeLifted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionTakeLifted(
      share: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;

  ActionTakeLifted copyWith({
    double? share,
  }) {
    return ActionTakeLifted(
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

    return other is ActionTakeLifted && share == other.share;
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

    return fullString ?? 'ActionTakeLifted';
  }
}

@immutable
class ActionGoToStage extends Action {
  const ActionGoToStage({
    required this.stage,
  }) : super();

  static ActionGoToStage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionGoToStage(
      stage: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String stage;

  ActionGoToStage copyWith({
    String? stage,
  }) {
    return ActionGoToStage(
      stage: stage ?? this.stage,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(stage);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionGoToStage && stage == other.stage;
  }

  @override
  int get hashCode => stage.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'stage: $stage'
          ')';
      return true;
    }());

    return fullString ?? 'ActionGoToStage';
  }
}

@immutable
class ActionRaiseMax extends Action {
  const ActionRaiseMax({
    required this.lift,
    required this.kind,
    required this.by,
  }) : super();

  static ActionRaiseMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionRaiseMax(
      lift: deserializer.deserializeString(),
      kind: MaxKind.deserialize(deserializer),
      by: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;
  final MaxKind kind;
  final Weight by;

  ActionRaiseMax copyWith({
    String? lift,
    MaxKind? kind,
    Weight? by,
  }) {
    return ActionRaiseMax(
      lift: lift ?? this.lift,
      kind: kind ?? this.kind,
      by: by ?? this.by,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(lift);
    kind.serialize(serializer);
    by.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionRaiseMax && lift == other.lift && kind == other.kind && by == other.by;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        kind,
        by,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'kind: $kind, '
          'by: $by'
          ')';
      return true;
    }());

    return fullString ?? 'ActionRaiseMax';
  }
}
