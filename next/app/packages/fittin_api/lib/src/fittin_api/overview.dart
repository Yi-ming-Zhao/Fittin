// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Overview {
  const Overview({
    required this.workouts,
    required this.workouts30d,
    required this.trainedDays30d,
    required this.volume30d,
    required this.workoutsWeek,
    required this.hardSetsWeek,
    required this.volumeWeek,
    this.mostImproved,
    this.topMuscle,
  });

  static Overview deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Overview(
      workouts: deserializer.deserializeUint32(),
      workouts30d: deserializer.deserializeUint32(),
      trainedDays30d: deserializer.deserializeUint32(),
      volume30d: Weight.deserialize(deserializer),
      workoutsWeek: deserializer.deserializeUint32(),
      hardSetsWeek: deserializer.deserializeUint32(),
      volumeWeek: Weight.deserialize(deserializer),
      mostImproved: TraitHelpers.deserializeOptionImproved(deserializer),
      topMuscle: TraitHelpers.deserializeOptionTopMuscle(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Overview bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Overview.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int workouts;
  final int workouts30d;
  final int trainedDays30d;
  final Weight volume30d;
  final int workoutsWeek;
  final int hardSetsWeek;
  final Weight volumeWeek;
  final Improved? mostImproved;
  final TopMuscle? topMuscle;

  Overview copyWith({
    int? workouts,
    int? workouts30d,
    int? trainedDays30d,
    Weight? volume30d,
    int? workoutsWeek,
    int? hardSetsWeek,
    Weight? volumeWeek,
    Improved? Function()? mostImproved,
    TopMuscle? Function()? topMuscle,
  }) {
    return Overview(
      workouts: workouts ?? this.workouts,
      workouts30d: workouts30d ?? this.workouts30d,
      trainedDays30d: trainedDays30d ?? this.trainedDays30d,
      volume30d: volume30d ?? this.volume30d,
      workoutsWeek: workoutsWeek ?? this.workoutsWeek,
      hardSetsWeek: hardSetsWeek ?? this.hardSetsWeek,
      volumeWeek: volumeWeek ?? this.volumeWeek,
      mostImproved: mostImproved == null ? this.mostImproved : mostImproved(),
      topMuscle: topMuscle == null ? this.topMuscle : topMuscle(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(workouts);
    serializer.serializeUint32(workouts30d);
    serializer.serializeUint32(trainedDays30d);
    volume30d.serialize(serializer);
    serializer.serializeUint32(workoutsWeek);
    serializer.serializeUint32(hardSetsWeek);
    volumeWeek.serialize(serializer);
    TraitHelpers.serializeOptionImproved(mostImproved, serializer);
    TraitHelpers.serializeOptionTopMuscle(topMuscle, serializer);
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

    return other is Overview &&
        workouts == other.workouts &&
        workouts30d == other.workouts30d &&
        trainedDays30d == other.trainedDays30d &&
        volume30d == other.volume30d &&
        workoutsWeek == other.workoutsWeek &&
        hardSetsWeek == other.hardSetsWeek &&
        volumeWeek == other.volumeWeek &&
        mostImproved == other.mostImproved &&
        topMuscle == other.topMuscle;
  }

  @override
  int get hashCode => Object.hash(
        workouts,
        workouts30d,
        trainedDays30d,
        volume30d,
        workoutsWeek,
        hardSetsWeek,
        volumeWeek,
        mostImproved,
        topMuscle,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workouts: $workouts, '
          'workouts30d: $workouts30d, '
          'trainedDays30d: $trainedDays30d, '
          'volume30d: $volume30d, '
          'workoutsWeek: $workoutsWeek, '
          'hardSetsWeek: $hardSetsWeek, '
          'volumeWeek: $volumeWeek, '
          'mostImproved: $mostImproved, '
          'topMuscle: $topMuscle'
          ')';
      return true;
    }());

    return fullString ?? 'Overview';
  }
}
