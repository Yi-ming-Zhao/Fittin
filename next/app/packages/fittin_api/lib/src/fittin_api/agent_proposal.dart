// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentProposal {
  const AgentProposal({
    required this.id,
    required this.at,
    required this.kind,
    required this.subject,
    required this.why,
    required this.rows,
    required this.effects,
    required this.state,
    this.decidedAt,
    required this.canUndo,
    this.copy,
  });

  static AgentProposal deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentProposal(
      id: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      kind: AgentChange.deserialize(deserializer),
      subject: deserializer.deserializeString(),
      why: deserializer.deserializeString(),
      rows: TraitHelpers.deserializeVectorChangeRow(deserializer),
      effects: TraitHelpers.deserializeVectorDifference(deserializer),
      state: ProposalState.deserialize(deserializer),
      decidedAt: TraitHelpers.deserializeOptionF64(deserializer),
      canUndo: deserializer.deserializeBool(),
      copy: TraitHelpers.deserializeOptionProgramCopy(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentProposal bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentProposal.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final double at;
  final AgentChange kind;
  final String subject;
  final String why;
  final List<ChangeRow> rows;
  final List<Difference> effects;
  final ProposalState state;
  final double? decidedAt;
  final bool canUndo;
  final ProgramCopy? copy;

  AgentProposal copyWith({
    String? id,
    double? at,
    AgentChange? kind,
    String? subject,
    String? why,
    List<ChangeRow>? rows,
    List<Difference>? effects,
    ProposalState? state,
    double? Function()? decidedAt,
    bool? canUndo,
    ProgramCopy? Function()? copy,
  }) {
    return AgentProposal(
      id: id ?? this.id,
      at: at ?? this.at,
      kind: kind ?? this.kind,
      subject: subject ?? this.subject,
      why: why ?? this.why,
      rows: rows ?? this.rows,
      effects: effects ?? this.effects,
      state: state ?? this.state,
      decidedAt: decidedAt == null ? this.decidedAt : decidedAt(),
      canUndo: canUndo ?? this.canUndo,
      copy: copy == null ? this.copy : copy(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeFloat64(at);
    kind.serialize(serializer);
    serializer.serializeString(subject);
    serializer.serializeString(why);
    TraitHelpers.serializeVectorChangeRow(rows, serializer);
    TraitHelpers.serializeVectorDifference(effects, serializer);
    state.serialize(serializer);
    TraitHelpers.serializeOptionF64(decidedAt, serializer);
    serializer.serializeBool(canUndo);
    TraitHelpers.serializeOptionProgramCopy(copy, serializer);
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

    return other is AgentProposal
      && id == other.id
      && at == other.at
      && kind == other.kind
      && subject == other.subject
      && why == other.why
      && listEquals(rows, other.rows)
      && listEquals(effects, other.effects)
      && state == other.state
      && decidedAt == other.decidedAt
      && canUndo == other.canUndo
      && copy == other.copy;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        kind,
        subject,
        why,
        rows,
        effects,
        state,
        decidedAt,
        canUndo,
        copy,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'kind: $kind, '
        'subject: $subject, '
        'why: $why, '
        'rows: $rows, '
        'effects: $effects, '
        'state: $state, '
        'decidedAt: $decidedAt, '
        'canUndo: $canUndo, '
        'copy: $copy'
        ')';
      return true;
    }());

    return fullString ?? 'AgentProposal';
  }
}
