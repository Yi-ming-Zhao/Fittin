// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramView {
  const ProgramView({
    required this.program,
    required this.blocks,
    required this.tracks,
    required this.maxes,
    this.stopped,
  });

  static ProgramView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramView(
      program: ProgramCard.deserialize(deserializer),
      blocks: TraitHelpers.deserializeVectorBlockView(deserializer),
      tracks: TraitHelpers.deserializeVectorTrackView(deserializer),
      maxes: TraitHelpers.deserializeVectorMaxView(deserializer),
      stopped: TraitHelpers.deserializeOptionStoppedRun(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ProgramCard program;
  final List<BlockView> blocks;
  final List<TrackView> tracks;
  final List<MaxView> maxes;
  final StoppedRun? stopped;

  ProgramView copyWith({
    ProgramCard? program,
    List<BlockView>? blocks,
    List<TrackView>? tracks,
    List<MaxView>? maxes,
    StoppedRun? Function()? stopped,
  }) {
    return ProgramView(
      program: program ?? this.program,
      blocks: blocks ?? this.blocks,
      tracks: tracks ?? this.tracks,
      maxes: maxes ?? this.maxes,
      stopped: stopped == null ? this.stopped : stopped(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    program.serialize(serializer);
    TraitHelpers.serializeVectorBlockView(blocks, serializer);
    TraitHelpers.serializeVectorTrackView(tracks, serializer);
    TraitHelpers.serializeVectorMaxView(maxes, serializer);
    TraitHelpers.serializeOptionStoppedRun(stopped, serializer);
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

    return other is ProgramView &&
        program == other.program &&
        listEquals(blocks, other.blocks) &&
        listEquals(tracks, other.tracks) &&
        listEquals(maxes, other.maxes) &&
        stopped == other.stopped;
  }

  @override
  int get hashCode => Object.hash(
        program,
        blocks,
        tracks,
        maxes,
        stopped,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'program: $program, '
          'blocks: $blocks, '
          'tracks: $tracks, '
          'maxes: $maxes, '
          'stopped: $stopped'
          ')';
      return true;
    }());

    return fullString ?? 'ProgramView';
  }
}
