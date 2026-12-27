// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ChatPhase {
  const ChatPhase();

  void serialize(BinarySerializer serializer);

  static ChatPhase deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ChatPhaseIdle.load(deserializer);
      case 1: return ChatPhaseConnecting.load(deserializer);
      case 2: return ChatPhaseThinking.load(deserializer);
      case 3: return ChatPhaseWriting.load(deserializer);
      case 4: return ChatPhaseReading.load(deserializer);
      case 5: return ChatPhaseWaiting.load(deserializer);
      case 6: return ChatPhaseFailed.load(deserializer);
      default: throw Exception('Unknown variant index for ChatPhase: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ChatPhase bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatPhase.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ChatPhaseIdle extends ChatPhase {
  const ChatPhaseIdle(
  ) : super();

  static ChatPhaseIdle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseIdle(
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

    return other is ChatPhaseIdle;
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

    return fullString ?? 'ChatPhaseIdle';
  }
}

@immutable
class ChatPhaseConnecting extends ChatPhase {
  const ChatPhaseConnecting(
  ) : super();

  static ChatPhaseConnecting load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseConnecting(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatPhaseConnecting;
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

    return fullString ?? 'ChatPhaseConnecting';
  }
}

@immutable
class ChatPhaseThinking extends ChatPhase {
  const ChatPhaseThinking(
  ) : super();

  static ChatPhaseThinking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseThinking(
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

    return other is ChatPhaseThinking;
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

    return fullString ?? 'ChatPhaseThinking';
  }
}

@immutable
class ChatPhaseWriting extends ChatPhase {
  const ChatPhaseWriting(
  ) : super();

  static ChatPhaseWriting load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseWriting(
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

    return other is ChatPhaseWriting;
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

    return fullString ?? 'ChatPhaseWriting';
  }
}

@immutable
class ChatPhaseReading extends ChatPhase {
  const ChatPhaseReading({
    required this.tool,
  }) : super();

  static ChatPhaseReading load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseReading(
      tool: AgentTool.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentTool tool;

  ChatPhaseReading copyWith({
    AgentTool? tool,
  }) {
    return ChatPhaseReading(
      tool: tool ?? this.tool,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    tool.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatPhaseReading
      && tool == other.tool;
  }

  @override
  int get hashCode => tool.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'tool: $tool'
        ')';
      return true;
    }());

    return fullString ?? 'ChatPhaseReading';
  }
}

@immutable
class ChatPhaseWaiting extends ChatPhase {
  const ChatPhaseWaiting(
  ) : super();

  static ChatPhaseWaiting load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseWaiting(
    );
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

    return other is ChatPhaseWaiting;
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

    return fullString ?? 'ChatPhaseWaiting';
  }
}

@immutable
class ChatPhaseFailed extends ChatPhase {
  const ChatPhaseFailed({
    required this.value,
  }) : super();

  static ChatPhaseFailed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatPhaseFailed(
      value: AgentFault.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentFault value;

  ChatPhaseFailed copyWith({
    AgentFault? value,
  }) {
    return ChatPhaseFailed(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatPhaseFailed
      && value == other.value;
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

    return fullString ?? 'ChatPhaseFailed';
  }
}
