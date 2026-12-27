// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ReviewedOnly {
  const ReviewedOnly({
    required this.exercise,
    this.setup,
  });

  static ReviewedOnly deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReviewedOnly(
      exercise: deserializer.deserializeString(),
      setup: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ReviewedOnly bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReviewedOnly.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String exercise;
  final String? setup;

  ReviewedOnly copyWith({
    String? exercise,
    String? Function()? setup,
  }) {
    return ReviewedOnly(
      exercise: exercise ?? this.exercise,
      setup: setup == null ? this.setup : setup(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(exercise);
    TraitHelpers.serializeOptionStr(setup, serializer);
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

    return other is ReviewedOnly
      && exercise == other.exercise
      && setup == other.setup;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        setup,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'setup: $setup'
        ')';
      return true;
    }());

    return fullString ?? 'ReviewedOnly';
  }
}
