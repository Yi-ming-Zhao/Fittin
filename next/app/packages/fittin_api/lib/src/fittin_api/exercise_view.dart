// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseView {
  const ExerciseView({
    required this.card,
    required this.aliases,
    required this.form,
    this.copiedFrom,
    required this.deleted,
    this.warmUps,
  });

  static ExerciseView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseView(
      card: ExerciseCard.deserialize(deserializer),
      aliases: TraitHelpers.deserializeVectorStr(deserializer),
      form: ExerciseForm.deserialize(deserializer),
      copiedFrom: TraitHelpers.deserializeOptionExerciseName(deserializer),
      deleted: deserializer.deserializeBool(),
      warmUps: TraitHelpers.deserializeOptionBool(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseCard card;
  final List<String> aliases;
  final ExerciseForm form;
  final ExerciseName? copiedFrom;
  final bool deleted;
  final bool? warmUps;

  ExerciseView copyWith({
    ExerciseCard? card,
    List<String>? aliases,
    ExerciseForm? form,
    ExerciseName? Function()? copiedFrom,
    bool? deleted,
    bool? Function()? warmUps,
  }) {
    return ExerciseView(
      card: card ?? this.card,
      aliases: aliases ?? this.aliases,
      form: form ?? this.form,
      copiedFrom: copiedFrom == null ? this.copiedFrom : copiedFrom(),
      deleted: deleted ?? this.deleted,
      warmUps: warmUps == null ? this.warmUps : warmUps(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    card.serialize(serializer);
    TraitHelpers.serializeVectorStr(aliases, serializer);
    form.serialize(serializer);
    TraitHelpers.serializeOptionExerciseName(copiedFrom, serializer);
    serializer.serializeBool(deleted);
    TraitHelpers.serializeOptionBool(warmUps, serializer);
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

    return other is ExerciseView &&
        card == other.card &&
        listEquals(aliases, other.aliases) &&
        form == other.form &&
        copiedFrom == other.copiedFrom &&
        deleted == other.deleted &&
        warmUps == other.warmUps;
  }

  @override
  int get hashCode => Object.hash(
        card,
        aliases,
        form,
        copiedFrom,
        deleted,
        warmUps,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'card: $card, '
          'aliases: $aliases, '
          'form: $form, '
          'copiedFrom: $copiedFrom, '
          'deleted: $deleted, '
          'warmUps: $warmUps'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseView';
  }
}
