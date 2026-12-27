// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BlockForm {
  const BlockForm({
    required this.name,
    required this.weeks,
    required this.review,
  });

  static BlockForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BlockForm(
      name: EditText.deserialize(deserializer),
      weeks: TraitHelpers.deserializeVectorWeekForm(deserializer),
      review: TraitHelpers.deserializeVectorReviewForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BlockForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BlockForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final EditText name;
  final List<WeekForm> weeks;
  final List<ReviewForm> review;

  BlockForm copyWith({
    EditText? name,
    List<WeekForm>? weeks,
    List<ReviewForm>? review,
  }) {
    return BlockForm(
      name: name ?? this.name,
      weeks: weeks ?? this.weeks,
      review: review ?? this.review,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    name.serialize(serializer);
    TraitHelpers.serializeVectorWeekForm(weeks, serializer);
    TraitHelpers.serializeVectorReviewForm(review, serializer);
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

    return other is BlockForm &&
        name == other.name &&
        listEquals(weeks, other.weeks) &&
        listEquals(review, other.review);
  }

  @override
  int get hashCode => Object.hash(
        name,
        weeks,
        review,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'name: $name, '
          'weeks: $weeks, '
          'review: $review'
          ')';
      return true;
    }());

    return fullString ?? 'BlockForm';
  }
}
