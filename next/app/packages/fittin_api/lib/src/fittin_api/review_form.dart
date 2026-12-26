// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ReviewForm {
  const ReviewForm({
    required this.lift,
    required this.add,
  });

  static ReviewForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReviewForm(
      lift: deserializer.deserializeString(),
      add: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ReviewForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReviewForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String lift;
  final Weight add;

  ReviewForm copyWith({
    String? lift,
    Weight? add,
  }) {
    return ReviewForm(
      lift: lift ?? this.lift,
      add: add ?? this.add,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(lift);
    add.serialize(serializer);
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

    return other is ReviewForm
      && lift == other.lift
      && add == other.add;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        add,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lift: $lift, '
        'add: $add'
        ')';
      return true;
    }());

    return fullString ?? 'ReviewForm';
  }
}
