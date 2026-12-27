// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MuscleLoad {
  const MuscleLoad({
    required this.first,
    required this.last,
    required this.hardSets,
    required this.unknown,
    required this.workouts,
    required this.muscles,
  });

  static MuscleLoad deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleLoad(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      hardSets: deserializer.deserializeUint32(),
      unknown: deserializer.deserializeUint32(),
      workouts: TraitHelpers.deserializeVectorStr(deserializer),
      muscles: TraitHelpers.deserializeVectorMuscleSets(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MuscleLoad bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MuscleLoad.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date first;
  final Date last;
  final int hardSets;
  final int unknown;
  final List<String> workouts;
  final List<MuscleSets> muscles;

  MuscleLoad copyWith({
    Date? first,
    Date? last,
    int? hardSets,
    int? unknown,
    List<String>? workouts,
    List<MuscleSets>? muscles,
  }) {
    return MuscleLoad(
      first: first ?? this.first,
      last: last ?? this.last,
      hardSets: hardSets ?? this.hardSets,
      unknown: unknown ?? this.unknown,
      workouts: workouts ?? this.workouts,
      muscles: muscles ?? this.muscles,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    first.serialize(serializer);
    last.serialize(serializer);
    serializer.serializeUint32(hardSets);
    serializer.serializeUint32(unknown);
    TraitHelpers.serializeVectorStr(workouts, serializer);
    TraitHelpers.serializeVectorMuscleSets(muscles, serializer);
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

    return other is MuscleLoad &&
        first == other.first &&
        last == other.last &&
        hardSets == other.hardSets &&
        unknown == other.unknown &&
        listEquals(workouts, other.workouts) &&
        listEquals(muscles, other.muscles);
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        hardSets,
        unknown,
        workouts,
        muscles,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'first: $first, '
          'last: $last, '
          'hardSets: $hardSets, '
          'unknown: $unknown, '
          'workouts: $workouts, '
          'muscles: $muscles'
          ')';
      return true;
    }());

    return fullString ?? 'MuscleLoad';
  }
}
