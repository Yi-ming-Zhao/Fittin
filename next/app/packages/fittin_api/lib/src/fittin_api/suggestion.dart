// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Suggestion {
  const Suggestion({
    required this.basis,
    required this.sure,
    required this.lessPercent,
    required this.done,
    required this.doneAt,
    this.max,
  });

  static Suggestion deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Suggestion(
      basis: SuggestionBasis.deserialize(deserializer),
      sure: Sureness.deserialize(deserializer),
      lessPercent: deserializer.deserializeFloat64(),
      done: DoneSet.deserialize(deserializer),
      doneAt: deserializer.deserializeFloat64(),
      max: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Suggestion bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Suggestion.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final SuggestionBasis basis;
  final Sureness sure;
  final double lessPercent;
  final DoneSet done;
  final double doneAt;
  final Weight? max;

  Suggestion copyWith({
    SuggestionBasis? basis,
    Sureness? sure,
    double? lessPercent,
    DoneSet? done,
    double? doneAt,
    Weight? Function()? max,
  }) {
    return Suggestion(
      basis: basis ?? this.basis,
      sure: sure ?? this.sure,
      lessPercent: lessPercent ?? this.lessPercent,
      done: done ?? this.done,
      doneAt: doneAt ?? this.doneAt,
      max: max == null ? this.max : max(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    basis.serialize(serializer);
    sure.serialize(serializer);
    serializer.serializeFloat64(lessPercent);
    done.serialize(serializer);
    serializer.serializeFloat64(doneAt);
    TraitHelpers.serializeOptionWeight(max, serializer);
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

    return other is Suggestion &&
        basis == other.basis &&
        sure == other.sure &&
        lessPercent == other.lessPercent &&
        done == other.done &&
        doneAt == other.doneAt &&
        max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        basis,
        sure,
        lessPercent,
        done,
        doneAt,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'basis: $basis, '
          'sure: $sure, '
          'lessPercent: $lessPercent, '
          'done: $done, '
          'doneAt: $doneAt, '
          'max: $max'
          ')';
      return true;
    }());

    return fullString ?? 'Suggestion';
  }
}
