// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Home {
  const Home({
    required this.settings,
    this.run,
    required this.open,
    required this.recent,
    required this.trends,
  });

  static Home deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Home(
      settings: Settings.deserialize(deserializer),
      run: TraitHelpers.deserializeOptionRunView(deserializer),
      open: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
      recent: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
      trends: TraitHelpers.deserializeVectorLiftTrend(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Home bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Home.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Settings settings;
  final RunView? run;
  final List<WorkoutCard> open;
  final List<WorkoutCard> recent;
  final List<LiftTrend> trends;

  Home copyWith({
    Settings? settings,
    RunView? Function()? run,
    List<WorkoutCard>? open,
    List<WorkoutCard>? recent,
    List<LiftTrend>? trends,
  }) {
    return Home(
      settings: settings ?? this.settings,
      run: run == null ? this.run : run(),
      open: open ?? this.open,
      recent: recent ?? this.recent,
      trends: trends ?? this.trends,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    settings.serialize(serializer);
    TraitHelpers.serializeOptionRunView(run, serializer);
    TraitHelpers.serializeVectorWorkoutCard(open, serializer);
    TraitHelpers.serializeVectorWorkoutCard(recent, serializer);
    TraitHelpers.serializeVectorLiftTrend(trends, serializer);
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

    return other is Home &&
        settings == other.settings &&
        run == other.run &&
        listEquals(open, other.open) &&
        listEquals(recent, other.recent) &&
        listEquals(trends, other.trends);
  }

  @override
  int get hashCode => Object.hash(
        settings,
        run,
        open,
        recent,
        trends,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'settings: $settings, '
          'run: $run, '
          'open: $open, '
          'recent: $recent, '
          'trends: $trends'
          ')';
      return true;
    }());

    return fullString ?? 'Home';
  }
}
