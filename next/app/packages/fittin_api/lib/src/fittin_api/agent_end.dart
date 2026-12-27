// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AgentEnd {
  const AgentEnd();

  void serialize(BinarySerializer serializer);

  static AgentEnd deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AgentEndDone.load(deserializer);
      case 1: return AgentEndRefused.load(deserializer);
      case 2: return AgentEndUnreachable.load(deserializer);
      case 3: return AgentEndTimedOut.load(deserializer);
      case 4: return AgentEndNoKey.load(deserializer);
      default: throw Exception('Unknown variant index for AgentEnd: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AgentEnd bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentEnd.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AgentEndDone extends AgentEnd {
  const AgentEndDone(
  ) : super();

  static AgentEndDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentEndDone(
    );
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

    return other is AgentEndDone;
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

    return fullString ?? 'AgentEndDone';
  }
}

@immutable
class AgentEndRefused extends AgentEnd {
  const AgentEndRefused({
    required this.status,
    required this.body,
  }) : super();

  static AgentEndRefused load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentEndRefused(
      status: deserializer.deserializeUint32(),
      body: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int status;
  final String body;

  AgentEndRefused copyWith({
    int? status,
    String? body,
  }) {
    return AgentEndRefused(
      status: status ?? this.status,
      body: body ?? this.body,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeUint32(status);
    serializer.serializeString(body);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentEndRefused
      && status == other.status
      && body == other.body;
  }

  @override
  int get hashCode => Object.hash(
        status,
        body,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'status: $status, '
        'body: $body'
        ')';
      return true;
    }());

    return fullString ?? 'AgentEndRefused';
  }
}

@immutable
class AgentEndUnreachable extends AgentEnd {
  const AgentEndUnreachable(
  ) : super();

  static AgentEndUnreachable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentEndUnreachable(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentEndUnreachable;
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

    return fullString ?? 'AgentEndUnreachable';
  }
}

@immutable
class AgentEndTimedOut extends AgentEnd {
  const AgentEndTimedOut(
  ) : super();

  static AgentEndTimedOut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentEndTimedOut(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentEndTimedOut;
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

    return fullString ?? 'AgentEndTimedOut';
  }
}

@immutable
class AgentEndNoKey extends AgentEnd {
  const AgentEndNoKey(
  ) : super();

  static AgentEndNoKey load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentEndNoKey(
    );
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

    return other is AgentEndNoKey;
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

    return fullString ?? 'AgentEndNoKey';
  }
}
