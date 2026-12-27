// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ClipNote {
  const ClipNote({
    required this.at,
    required this.text,
    required this.points,
    this.angle,
  });

  static ClipNote deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipNote(
      at: deserializer.deserializeFloat64(),
      text: deserializer.deserializeString(),
      points: TraitHelpers.deserializeVectorClipPoint(deserializer),
      angle: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ClipNote bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ClipNote.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double at;
  final String text;
  final List<ClipPoint> points;
  final double? angle;

  ClipNote copyWith({
    double? at,
    String? text,
    List<ClipPoint>? points,
    double? Function()? angle,
  }) {
    return ClipNote(
      at: at ?? this.at,
      text: text ?? this.text,
      points: points ?? this.points,
      angle: angle == null ? this.angle : angle(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(at);
    serializer.serializeString(text);
    TraitHelpers.serializeVectorClipPoint(points, serializer);
    TraitHelpers.serializeOptionF64(angle, serializer);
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

    return other is ClipNote
      && at == other.at
      && text == other.text
      && listEquals(points, other.points)
      && angle == other.angle;
  }

  @override
  int get hashCode => Object.hash(
        at,
        text,
        points,
        angle,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'text: $text, '
        'points: $points, '
        'angle: $angle'
        ')';
      return true;
    }());

    return fullString ?? 'ClipNote';
  }
}
