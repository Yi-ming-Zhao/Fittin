// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AgentTestResult {
  const AgentTestResult();

  void serialize(BinarySerializer serializer);

  static AgentTestResult deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AgentTestResultTools.load(deserializer);
      case 1: return AgentTestResultChatOnly.load(deserializer);
      case 2: return AgentTestResultFailed.load(deserializer);
      default: throw Exception('Unknown variant index for AgentTestResult: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AgentTestResult bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentTestResult.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AgentTestResultTools extends AgentTestResult {
  const AgentTestResultTools(
  ) : super();

  static AgentTestResultTools load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentTestResultTools(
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

    return other is AgentTestResultTools;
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

    return fullString ?? 'AgentTestResultTools';
  }
}

@immutable
class AgentTestResultChatOnly extends AgentTestResult {
  const AgentTestResultChatOnly(
  ) : super();

  static AgentTestResultChatOnly load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentTestResultChatOnly(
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

    return other is AgentTestResultChatOnly;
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

    return fullString ?? 'AgentTestResultChatOnly';
  }
}

@immutable
class AgentTestResultFailed extends AgentTestResult {
  const AgentTestResultFailed({
    required this.value,
  }) : super();

  static AgentTestResultFailed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentTestResultFailed(
      value: AgentFault.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentFault value;

  AgentTestResultFailed copyWith({
    AgentFault? value,
  }) {
    return AgentTestResultFailed(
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

    return other is AgentTestResultFailed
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

    return fullString ?? 'AgentTestResultFailed';
  }
}
