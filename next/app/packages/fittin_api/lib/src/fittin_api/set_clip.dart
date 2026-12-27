// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class SetClip {
  const SetClip({
    required this.id,
    required this.workout,
    required this.set,
    required this.at,
    required this.file,
    required this.bytes,
    required this.seconds,
    this.from,
    this.to,
    required this.aspect,
    required this.notes,
  });

  static SetClip deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SetClip(
      id: deserializer.deserializeString(),
      workout: deserializer.deserializeString(),
      set: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      file: deserializer.deserializeString(),
      bytes: deserializer.deserializeFloat64(),
      seconds: deserializer.deserializeFloat64(),
      from: TraitHelpers.deserializeOptionF64(deserializer),
      to: TraitHelpers.deserializeOptionF64(deserializer),
      aspect: deserializer.deserializeFloat64(),
      notes: TraitHelpers.deserializeVectorClipNote(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static SetClip bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SetClip.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String workout;
  final String set;
  final double at;
  final String file;
  final double bytes;
  final double seconds;
  final double? from;
  final double? to;
  final double aspect;
  final List<ClipNote> notes;

  SetClip copyWith({
    String? id,
    String? workout,
    String? set,
    double? at,
    String? file,
    double? bytes,
    double? seconds,
    double? Function()? from,
    double? Function()? to,
    double? aspect,
    List<ClipNote>? notes,
  }) {
    return SetClip(
      id: id ?? this.id,
      workout: workout ?? this.workout,
      set: set ?? this.set,
      at: at ?? this.at,
      file: file ?? this.file,
      bytes: bytes ?? this.bytes,
      seconds: seconds ?? this.seconds,
      from: from == null ? this.from : from(),
      to: to == null ? this.to : to(),
      aspect: aspect ?? this.aspect,
      notes: notes ?? this.notes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(workout);
    serializer.serializeString(set);
    serializer.serializeFloat64(at);
    serializer.serializeString(file);
    serializer.serializeFloat64(bytes);
    serializer.serializeFloat64(seconds);
    TraitHelpers.serializeOptionF64(from, serializer);
    TraitHelpers.serializeOptionF64(to, serializer);
    serializer.serializeFloat64(aspect);
    TraitHelpers.serializeVectorClipNote(notes, serializer);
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

    return other is SetClip
      && id == other.id
      && workout == other.workout
      && set == other.set
      && at == other.at
      && file == other.file
      && bytes == other.bytes
      && seconds == other.seconds
      && from == other.from
      && to == other.to
      && aspect == other.aspect
      && listEquals(notes, other.notes);
  }

  @override
  int get hashCode => Object.hash(
        id,
        workout,
        set,
        at,
        file,
        bytes,
        seconds,
        from,
        to,
        aspect,
        notes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'workout: $workout, '
        'set: $set, '
        'at: $at, '
        'file: $file, '
        'bytes: $bytes, '
        'seconds: $seconds, '
        'from: $from, '
        'to: $to, '
        'aspect: $aspect, '
        'notes: $notes'
        ')';
      return true;
    }());

    return fullString ?? 'SetClip';
  }
}
