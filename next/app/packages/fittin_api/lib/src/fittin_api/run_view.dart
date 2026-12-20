// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RunView {
  const RunView({
    required this.id,
    required this.program,
    required this.round,
    required this.block,
    required this.week,
    required this.blockName,
    required this.weekName,
    required this.weekKind,
    required this.blocks,
    required this.weeks,
    required this.finished,
    required this.days,
    this.nextDay,
    required this.maxes,
    required this.proposals,
  });

  static RunView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RunView(
      id: deserializer.deserializeString(),
      program: deserializer.deserializeString(),
      round: deserializer.deserializeUint32(),
      block: deserializer.deserializeUint32(),
      week: deserializer.deserializeUint32(),
      blockName: deserializer.deserializeString(),
      weekName: deserializer.deserializeString(),
      weekKind: WeekKind.deserialize(deserializer),
      blocks: deserializer.deserializeUint32(),
      weeks: deserializer.deserializeUint32(),
      finished: deserializer.deserializeBool(),
      days: TraitHelpers.deserializeVectorDayCard(deserializer),
      nextDay: TraitHelpers.deserializeOptionU32(deserializer),
      maxes: TraitHelpers.deserializeVectorMaxView(deserializer),
      proposals: TraitHelpers.deserializeVectorProposalView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RunView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RunView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String program;
  final int round;
  final int block;
  final int week;
  final String blockName;
  final String weekName;
  final WeekKind weekKind;
  final int blocks;
  final int weeks;
  final bool finished;
  final List<DayCard> days;
  final int? nextDay;
  final List<MaxView> maxes;
  final List<ProposalView> proposals;

  RunView copyWith({
    String? id,
    String? program,
    int? round,
    int? block,
    int? week,
    String? blockName,
    String? weekName,
    WeekKind? weekKind,
    int? blocks,
    int? weeks,
    bool? finished,
    List<DayCard>? days,
    int? Function()? nextDay,
    List<MaxView>? maxes,
    List<ProposalView>? proposals,
  }) {
    return RunView(
      id: id ?? this.id,
      program: program ?? this.program,
      round: round ?? this.round,
      block: block ?? this.block,
      week: week ?? this.week,
      blockName: blockName ?? this.blockName,
      weekName: weekName ?? this.weekName,
      weekKind: weekKind ?? this.weekKind,
      blocks: blocks ?? this.blocks,
      weeks: weeks ?? this.weeks,
      finished: finished ?? this.finished,
      days: days ?? this.days,
      nextDay: nextDay == null ? this.nextDay : nextDay(),
      maxes: maxes ?? this.maxes,
      proposals: proposals ?? this.proposals,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(program);
    serializer.serializeUint32(round);
    serializer.serializeUint32(block);
    serializer.serializeUint32(week);
    serializer.serializeString(blockName);
    serializer.serializeString(weekName);
    weekKind.serialize(serializer);
    serializer.serializeUint32(blocks);
    serializer.serializeUint32(weeks);
    serializer.serializeBool(finished);
    TraitHelpers.serializeVectorDayCard(days, serializer);
    TraitHelpers.serializeOptionU32(nextDay, serializer);
    TraitHelpers.serializeVectorMaxView(maxes, serializer);
    TraitHelpers.serializeVectorProposalView(proposals, serializer);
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

    return other is RunView
      && id == other.id
      && program == other.program
      && round == other.round
      && block == other.block
      && week == other.week
      && blockName == other.blockName
      && weekName == other.weekName
      && weekKind == other.weekKind
      && blocks == other.blocks
      && weeks == other.weeks
      && finished == other.finished
      && listEquals(days, other.days)
      && nextDay == other.nextDay
      && listEquals(maxes, other.maxes)
      && listEquals(proposals, other.proposals);
  }

  @override
  int get hashCode => Object.hash(
        id,
        program,
        round,
        block,
        week,
        blockName,
        weekName,
        weekKind,
        blocks,
        weeks,
        finished,
        days,
        nextDay,
        maxes,
        proposals,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'program: $program, '
        'round: $round, '
        'block: $block, '
        'week: $week, '
        'blockName: $blockName, '
        'weekName: $weekName, '
        'weekKind: $weekKind, '
        'blocks: $blocks, '
        'weeks: $weeks, '
        'finished: $finished, '
        'days: $days, '
        'nextDay: $nextDay, '
        'maxes: $maxes, '
        'proposals: $proposals'
        ')';
      return true;
    }());

    return fullString ?? 'RunView';
  }
}
