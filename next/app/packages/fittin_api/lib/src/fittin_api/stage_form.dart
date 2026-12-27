// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class StageForm {
  const StageForm({
    required this.id,
    required this.name,
    required this.groups,
    required this.rules,
  });

  static StageForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StageForm(
      id: deserializer.deserializeString(),
      name: EditText.deserialize(deserializer),
      groups: TraitHelpers.deserializeVectorGroupForm(deserializer),
      rules: TraitHelpers.deserializeVectorRuleForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static StageForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = StageForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final EditText name;
  final List<GroupForm> groups;
  final List<RuleForm> rules;

  StageForm copyWith({
    String? id,
    EditText? name,
    List<GroupForm>? groups,
    List<RuleForm>? rules,
  }) {
    return StageForm(
      id: id ?? this.id,
      name: name ?? this.name,
      groups: groups ?? this.groups,
      rules: rules ?? this.rules,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    name.serialize(serializer);
    TraitHelpers.serializeVectorGroupForm(groups, serializer);
    TraitHelpers.serializeVectorRuleForm(rules, serializer);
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

    return other is StageForm &&
        id == other.id &&
        name == other.name &&
        listEquals(groups, other.groups) &&
        listEquals(rules, other.rules);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        groups,
        rules,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'name: $name, '
          'groups: $groups, '
          'rules: $rules'
          ')';
      return true;
    }());

    return fullString ?? 'StageForm';
  }
}
