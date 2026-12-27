// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramPlace {
  const ProgramPlace({
    this.lift,
    this.track,
    this.block,
    this.week,
    this.day,
    this.slot,
    this.stage,
    this.group,
    this.rule,
    this.review,
  });

  static ProgramPlace deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPlace(
      lift: TraitHelpers.deserializeOptionU32(deserializer),
      track: TraitHelpers.deserializeOptionU32(deserializer),
      block: TraitHelpers.deserializeOptionU32(deserializer),
      week: TraitHelpers.deserializeOptionU32(deserializer),
      day: TraitHelpers.deserializeOptionU32(deserializer),
      slot: TraitHelpers.deserializeOptionU32(deserializer),
      stage: TraitHelpers.deserializeOptionU32(deserializer),
      group: TraitHelpers.deserializeOptionU32(deserializer),
      rule: TraitHelpers.deserializeOptionU32(deserializer),
      review: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramPlace bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramPlace.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int? lift;
  final int? track;
  final int? block;
  final int? week;
  final int? day;
  final int? slot;
  final int? stage;
  final int? group;
  final int? rule;
  final int? review;

  ProgramPlace copyWith({
    int? Function()? lift,
    int? Function()? track,
    int? Function()? block,
    int? Function()? week,
    int? Function()? day,
    int? Function()? slot,
    int? Function()? stage,
    int? Function()? group,
    int? Function()? rule,
    int? Function()? review,
  }) {
    return ProgramPlace(
      lift: lift == null ? this.lift : lift(),
      track: track == null ? this.track : track(),
      block: block == null ? this.block : block(),
      week: week == null ? this.week : week(),
      day: day == null ? this.day : day(),
      slot: slot == null ? this.slot : slot(),
      stage: stage == null ? this.stage : stage(),
      group: group == null ? this.group : group(),
      rule: rule == null ? this.rule : rule(),
      review: review == null ? this.review : review(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionU32(lift, serializer);
    TraitHelpers.serializeOptionU32(track, serializer);
    TraitHelpers.serializeOptionU32(block, serializer);
    TraitHelpers.serializeOptionU32(week, serializer);
    TraitHelpers.serializeOptionU32(day, serializer);
    TraitHelpers.serializeOptionU32(slot, serializer);
    TraitHelpers.serializeOptionU32(stage, serializer);
    TraitHelpers.serializeOptionU32(group, serializer);
    TraitHelpers.serializeOptionU32(rule, serializer);
    TraitHelpers.serializeOptionU32(review, serializer);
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

    return other is ProgramPlace &&
        lift == other.lift &&
        track == other.track &&
        block == other.block &&
        week == other.week &&
        day == other.day &&
        slot == other.slot &&
        stage == other.stage &&
        group == other.group &&
        rule == other.rule &&
        review == other.review;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        track,
        block,
        week,
        day,
        slot,
        stage,
        group,
        rule,
        review,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'track: $track, '
          'block: $block, '
          'week: $week, '
          'day: $day, '
          'slot: $slot, '
          'stage: $stage, '
          'group: $group, '
          'rule: $rule, '
          'review: $review'
          ')';
      return true;
    }());

    return fullString ?? 'ProgramPlace';
  }
}
