// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentTest {
  const AgentTest({
    this.call,
    this.result,
  });

  static AgentTest deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentTest(
      call: TraitHelpers.deserializeOptionAgentCall(deserializer),
      result: TraitHelpers.deserializeOptionAgentTestResult(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentTest bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentTest.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final AgentCall? call;
  final AgentTestResult? result;

  AgentTest copyWith({
    AgentCall? Function()? call,
    AgentTestResult? Function()? result,
  }) {
    return AgentTest(
      call: call == null ? this.call : call(),
      result: result == null ? this.result : result(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionAgentCall(call, serializer);
    TraitHelpers.serializeOptionAgentTestResult(result, serializer);
    serializer.decreaseContainerDepth();
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentTest
      && call == other.call
      && result == other.result;
  }

  @override
  int get hashCode => Object.hash(
        call,
        result,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'call: $call, '
        'result: $result'
        ')';
      return true;
    }());

    return fullString ?? 'AgentTest';
  }
}
