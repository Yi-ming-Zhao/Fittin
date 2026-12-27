// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ChatItem {
  const ChatItem();

  void serialize(BinarySerializer serializer);

  static ChatItem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ChatItemQuestion.load(deserializer);
      case 1: return ChatItemAnswer.load(deserializer);
      case 2: return ChatItemRead.load(deserializer);
      case 3: return ChatItemChart.load(deserializer);
      case 4: return ChatItemProposal.load(deserializer);
      case 5: return ChatItemShortened.load(deserializer);
      default: throw Exception('Unknown variant index for ChatItem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ChatItem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatItem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ChatItemQuestion extends ChatItem {
  const ChatItemQuestion({
    required this.id,
    required this.at,
    required this.text,
    required this.steered,
  }) : super();

  static ChatItemQuestion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatItemQuestion(
      id: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      text: deserializer.deserializeString(),
      steered: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final double at;
  final String text;
  final bool steered;

  ChatItemQuestion copyWith({
    String? id,
    double? at,
    String? text,
    bool? steered,
  }) {
    return ChatItemQuestion(
      id: id ?? this.id,
      at: at ?? this.at,
      text: text ?? this.text,
      steered: steered ?? this.steered,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(id);
    serializer.serializeFloat64(at);
    serializer.serializeString(text);
    serializer.serializeBool(steered);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatItemQuestion
      && id == other.id
      && at == other.at
      && text == other.text
      && steered == other.steered;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        text,
        steered,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'text: $text, '
        'steered: $steered'
        ')';
      return true;
    }());

    return fullString ?? 'ChatItemQuestion';
  }
}

@immutable
class ChatItemAnswer extends ChatItem {
  const ChatItemAnswer({
    required this.id,
    required this.blocks,
    required this.plain,
    required this.end,
    this.tokens,
  }) : super();

  static ChatItemAnswer load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatItemAnswer(
      id: deserializer.deserializeString(),
      blocks: TraitHelpers.deserializeVectorTextBlock(deserializer),
      plain: deserializer.deserializeString(),
      end: AnswerEnd.deserialize(deserializer),
      tokens: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final List<TextBlock> blocks;
  final String plain;
  final AnswerEnd end;
  final int? tokens;

  ChatItemAnswer copyWith({
    String? id,
    List<TextBlock>? blocks,
    String? plain,
    AnswerEnd? end,
    int? Function()? tokens,
  }) {
    return ChatItemAnswer(
      id: id ?? this.id,
      blocks: blocks ?? this.blocks,
      plain: plain ?? this.plain,
      end: end ?? this.end,
      tokens: tokens == null ? this.tokens : tokens(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(id);
    TraitHelpers.serializeVectorTextBlock(blocks, serializer);
    serializer.serializeString(plain);
    end.serialize(serializer);
    TraitHelpers.serializeOptionU32(tokens, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatItemAnswer
      && id == other.id
      && listEquals(blocks, other.blocks)
      && plain == other.plain
      && end == other.end
      && tokens == other.tokens;
  }

  @override
  int get hashCode => Object.hash(
        id,
        blocks,
        plain,
        end,
        tokens,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'blocks: $blocks, '
        'plain: $plain, '
        'end: $end, '
        'tokens: $tokens'
        ')';
      return true;
    }());

    return fullString ?? 'ChatItemAnswer';
  }
}

@immutable
class ChatItemRead extends ChatItem {
  const ChatItemRead({
    required this.value,
  }) : super();

  static ChatItemRead load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatItemRead(
      value: ToolLine.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ToolLine value;

  ChatItemRead copyWith({
    ToolLine? value,
  }) {
    return ChatItemRead(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatItemRead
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

    return fullString ?? 'ChatItemRead';
  }
}

@immutable
class ChatItemChart extends ChatItem {
  const ChatItemChart({
    required this.value,
  }) : super();

  static ChatItemChart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatItemChart(
      value: ChatChart.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ChatChart value;

  ChatItemChart copyWith({
    ChatChart? value,
  }) {
    return ChatItemChart(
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

    return other is ChatItemChart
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

    return fullString ?? 'ChatItemChart';
  }
}

@immutable
class ChatItemProposal extends ChatItem {
  const ChatItemProposal({
    required this.value,
  }) : super();

  static ChatItemProposal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatItemProposal(
      value: AgentProposal.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentProposal value;

  ChatItemProposal copyWith({
    AgentProposal? value,
  }) {
    return ChatItemProposal(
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

    return other is ChatItemProposal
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

    return fullString ?? 'ChatItemProposal';
  }
}

@immutable
class ChatItemShortened extends ChatItem {
  const ChatItemShortened({
    required this.id,
  }) : super();

  static ChatItemShortened load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatItemShortened(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  ChatItemShortened copyWith({
    String? id,
  }) {
    return ChatItemShortened(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChatItemShortened
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'ChatItemShortened';
  }
}
