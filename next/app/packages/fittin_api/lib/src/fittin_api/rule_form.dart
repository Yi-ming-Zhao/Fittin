// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RuleForm {
  const RuleForm({
    required this.when,
    required this.then,
  });

  static RuleForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RuleForm(
      when: TraitHelpers.deserializeVectorCondition(deserializer),
      then: TraitHelpers.deserializeVectorActionForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RuleForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RuleForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<Condition> when;
  final List<ActionForm> then;

  RuleForm copyWith({
    List<Condition>? when,
    List<ActionForm>? then,
  }) {
    return RuleForm(
      when: when ?? this.when,
      then: then ?? this.then,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorCondition(when, serializer);
    TraitHelpers.serializeVectorActionForm(then, serializer);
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

    return other is RuleForm
      && listEquals(when, other.when)
      && listEquals(then, other.then);
  }

  @override
  int get hashCode => Object.hash(
        when,
        then,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'when: $when, '
        'then: $then'
        ')';
      return true;
    }());

    return fullString ?? 'RuleForm';
  }
}
