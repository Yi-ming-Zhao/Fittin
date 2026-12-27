// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Draft {
  const Draft({
    this.form,
    this.changedAt,
  });

  static Draft deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Draft(
      form: TraitHelpers.deserializeOptionProgramForm(deserializer),
      changedAt: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Draft bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Draft.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ProgramForm? form;
  final double? changedAt;

  Draft copyWith({
    ProgramForm? Function()? form,
    double? Function()? changedAt,
  }) {
    return Draft(
      form: form == null ? this.form : form(),
      changedAt: changedAt == null ? this.changedAt : changedAt(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionProgramForm(form, serializer);
    TraitHelpers.serializeOptionF64(changedAt, serializer);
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

    return other is Draft
      && form == other.form
      && changedAt == other.changedAt;
  }

  @override
  int get hashCode => Object.hash(
        form,
        changedAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form, '
        'changedAt: $changedAt'
        ')';
      return true;
    }());

    return fullString ?? 'Draft';
  }
}
