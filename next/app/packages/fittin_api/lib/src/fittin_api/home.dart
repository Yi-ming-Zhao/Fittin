// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Home {
  const Home({
    required this.settings,
    this.run,
    required this.open,
  });

  static Home deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Home(
      settings: Settings.deserialize(deserializer),
      run: TraitHelpers.deserializeOptionRunView(deserializer),
      open: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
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

  Home copyWith({
    Settings? settings,
    RunView? Function()? run,
    List<WorkoutCard>? open,
  }) {
    return Home(
      settings: settings ?? this.settings,
      run: run == null ? this.run : run(),
      open: open ?? this.open,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    settings.serialize(serializer);
    TraitHelpers.serializeOptionRunView(run, serializer);
    TraitHelpers.serializeVectorWorkoutCard(open, serializer);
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

    return other is Home
      && settings == other.settings
      && run == other.run
      && listEquals(open, other.open);
  }

  @override
  int get hashCode => Object.hash(
        settings,
        run,
        open,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'settings: $settings, '
        'run: $run, '
        'open: $open'
        ')';
      return true;
    }());

    return fullString ?? 'Home';
  }
}
