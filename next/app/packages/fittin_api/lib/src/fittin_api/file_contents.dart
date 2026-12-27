// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FileContents {
  const FileContents({
    required this.exportedAt,
    required this.workouts,
    required this.sets,
    this.firstAt,
    this.lastAt,
    required this.programs,
    required this.exercises,
    required this.gyms,
    required this.palettes,
    required this.missing,
    required this.nothingHere,
  });

  static FileContents deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileContents(
      exportedAt: deserializer.deserializeFloat64(),
      workouts: FileCount.deserialize(deserializer),
      sets: deserializer.deserializeUint32(),
      firstAt: TraitHelpers.deserializeOptionF64(deserializer),
      lastAt: TraitHelpers.deserializeOptionF64(deserializer),
      programs: FileCount.deserialize(deserializer),
      exercises: FileCount.deserialize(deserializer),
      gyms: FileCount.deserialize(deserializer),
      palettes: FileCount.deserialize(deserializer),
      missing: deserializer.deserializeUint32(),
      nothingHere: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FileContents bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FileContents.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double exportedAt;
  final FileCount workouts;
  final int sets;
  final double? firstAt;
  final double? lastAt;
  final FileCount programs;
  final FileCount exercises;
  final FileCount gyms;
  final FileCount palettes;
  final int missing;
  final bool nothingHere;

  FileContents copyWith({
    double? exportedAt,
    FileCount? workouts,
    int? sets,
    double? Function()? firstAt,
    double? Function()? lastAt,
    FileCount? programs,
    FileCount? exercises,
    FileCount? gyms,
    FileCount? palettes,
    int? missing,
    bool? nothingHere,
  }) {
    return FileContents(
      exportedAt: exportedAt ?? this.exportedAt,
      workouts: workouts ?? this.workouts,
      sets: sets ?? this.sets,
      firstAt: firstAt == null ? this.firstAt : firstAt(),
      lastAt: lastAt == null ? this.lastAt : lastAt(),
      programs: programs ?? this.programs,
      exercises: exercises ?? this.exercises,
      gyms: gyms ?? this.gyms,
      palettes: palettes ?? this.palettes,
      missing: missing ?? this.missing,
      nothingHere: nothingHere ?? this.nothingHere,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(exportedAt);
    workouts.serialize(serializer);
    serializer.serializeUint32(sets);
    TraitHelpers.serializeOptionF64(firstAt, serializer);
    TraitHelpers.serializeOptionF64(lastAt, serializer);
    programs.serialize(serializer);
    exercises.serialize(serializer);
    gyms.serialize(serializer);
    palettes.serialize(serializer);
    serializer.serializeUint32(missing);
    serializer.serializeBool(nothingHere);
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

    return other is FileContents
      && exportedAt == other.exportedAt
      && workouts == other.workouts
      && sets == other.sets
      && firstAt == other.firstAt
      && lastAt == other.lastAt
      && programs == other.programs
      && exercises == other.exercises
      && gyms == other.gyms
      && palettes == other.palettes
      && missing == other.missing
      && nothingHere == other.nothingHere;
  }

  @override
  int get hashCode => Object.hash(
        exportedAt,
        workouts,
        sets,
        firstAt,
        lastAt,
        programs,
        exercises,
        gyms,
        palettes,
        missing,
        nothingHere,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exportedAt: $exportedAt, '
        'workouts: $workouts, '
        'sets: $sets, '
        'firstAt: $firstAt, '
        'lastAt: $lastAt, '
        'programs: $programs, '
        'exercises: $exercises, '
        'gyms: $gyms, '
        'palettes: $palettes, '
        'missing: $missing, '
        'nothingHere: $nothingHere'
        ')';
      return true;
    }());

    return fullString ?? 'FileContents';
  }
}
