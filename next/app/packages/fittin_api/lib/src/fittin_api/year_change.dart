// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class YearChange {
  const YearChange();

  void serialize(BinarySerializer serializer);

  static YearChange deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return YearChangeAddPhase.load(deserializer);
      case 1: return YearChangeAddRecovery.load(deserializer);
      case 2: return YearChangeMoveStart.load(deserializer);
      case 3: return YearChangeMoveEnd.load(deserializer);
      case 4: return YearChangeRename.load(deserializer);
      case 5: return YearChangeRemove.load(deserializer);
      default: throw Exception('Unknown variant index for YearChange: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static YearChange bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = YearChange.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class YearChangeAddPhase extends YearChange {
  const YearChangeAddPhase({
    required this.id,
    required this.name,
    required this.first,
    required this.content,
  }) : super();

  static YearChangeAddPhase load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearChangeAddPhase(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      first: Date.deserialize(deserializer),
      content: PhaseContent.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String name;
  final Date first;
  final PhaseContent content;

  YearChangeAddPhase copyWith({
    String? id,
    String? name,
    Date? first,
    PhaseContent? content,
  }) {
    return YearChangeAddPhase(
      id: id ?? this.id,
      name: name ?? this.name,
      first: first ?? this.first,
      content: content ?? this.content,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(id);
    serializer.serializeString(name);
    first.serialize(serializer);
    content.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is YearChangeAddPhase
      && id == other.id
      && name == other.name
      && first == other.first
      && content == other.content;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        first,
        content,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'first: $first, '
        'content: $content'
        ')';
      return true;
    }());

    return fullString ?? 'YearChangeAddPhase';
  }
}

@immutable
class YearChangeAddRecovery extends YearChange {
  const YearChangeAddRecovery({
    required this.id,
    required this.name,
    required this.first,
    required this.days,
  }) : super();

  static YearChangeAddRecovery load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearChangeAddRecovery(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      first: Date.deserialize(deserializer),
      days: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String name;
  final Date first;
  final int days;

  YearChangeAddRecovery copyWith({
    String? id,
    String? name,
    Date? first,
    int? days,
  }) {
    return YearChangeAddRecovery(
      id: id ?? this.id,
      name: name ?? this.name,
      first: first ?? this.first,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(id);
    serializer.serializeString(name);
    first.serialize(serializer);
    serializer.serializeUint32(days);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is YearChangeAddRecovery
      && id == other.id
      && name == other.name
      && first == other.first
      && days == other.days;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        first,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'first: $first, '
        'days: $days'
        ')';
      return true;
    }());

    return fullString ?? 'YearChangeAddRecovery';
  }
}

@immutable
class YearChangeMoveStart extends YearChange {
  const YearChangeMoveStart({
    required this.phase,
    required this.to,
  }) : super();

  static YearChangeMoveStart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearChangeMoveStart(
      phase: deserializer.deserializeString(),
      to: Date.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String phase;
  final Date to;

  YearChangeMoveStart copyWith({
    String? phase,
    Date? to,
  }) {
    return YearChangeMoveStart(
      phase: phase ?? this.phase,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(phase);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is YearChangeMoveStart
      && phase == other.phase
      && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        phase,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'phase: $phase, '
        'to: $to'
        ')';
      return true;
    }());

    return fullString ?? 'YearChangeMoveStart';
  }
}

@immutable
class YearChangeMoveEnd extends YearChange {
  const YearChangeMoveEnd({
    required this.phase,
    required this.to,
  }) : super();

  static YearChangeMoveEnd load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearChangeMoveEnd(
      phase: deserializer.deserializeString(),
      to: Date.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String phase;
  final Date to;

  YearChangeMoveEnd copyWith({
    String? phase,
    Date? to,
  }) {
    return YearChangeMoveEnd(
      phase: phase ?? this.phase,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(phase);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is YearChangeMoveEnd
      && phase == other.phase
      && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        phase,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'phase: $phase, '
        'to: $to'
        ')';
      return true;
    }());

    return fullString ?? 'YearChangeMoveEnd';
  }
}

@immutable
class YearChangeRename extends YearChange {
  const YearChangeRename({
    required this.phase,
    required this.name,
  }) : super();

  static YearChangeRename load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearChangeRename(
      phase: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String phase;
  final String name;

  YearChangeRename copyWith({
    String? phase,
    String? name,
  }) {
    return YearChangeRename(
      phase: phase ?? this.phase,
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(phase);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is YearChangeRename
      && phase == other.phase
      && name == other.name;
  }

  @override
  int get hashCode => Object.hash(
        phase,
        name,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'phase: $phase, '
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'YearChangeRename';
  }
}

@immutable
class YearChangeRemove extends YearChange {
  const YearChangeRemove({
    required this.phase,
  }) : super();

  static YearChangeRemove load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearChangeRemove(
      phase: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String phase;

  YearChangeRemove copyWith({
    String? phase,
  }) {
    return YearChangeRemove(
      phase: phase ?? this.phase,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(phase);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is YearChangeRemove
      && phase == other.phase;
  }

  @override
  int get hashCode => phase.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'phase: $phase'
        ')';
      return true;
    }());

    return fullString ?? 'YearChangeRemove';
  }
}
