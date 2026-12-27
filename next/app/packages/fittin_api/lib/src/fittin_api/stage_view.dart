// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class StageView {
  const StageView({
    required this.id,
    required this.name,
    required this.groups,
    required this.rules,
  });

  static StageView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StageView(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      groups: TraitHelpers.deserializeVectorGroupView(deserializer),
      rules: TraitHelpers.deserializeVectorRuleView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static StageView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = StageView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final List<GroupView> groups;
  final List<RuleView> rules;

  StageView copyWith({
    String? id,
    String? name,
    List<GroupView>? groups,
    List<RuleView>? rules,
  }) {
    return StageView(
      id: id ?? this.id,
      name: name ?? this.name,
      groups: groups ?? this.groups,
      rules: rules ?? this.rules,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    TraitHelpers.serializeVectorGroupView(groups, serializer);
    TraitHelpers.serializeVectorRuleView(rules, serializer);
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

    return other is StageView &&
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

    return fullString ?? 'StageView';
  }
}
