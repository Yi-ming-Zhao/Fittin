// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CheckInView {
  const CheckInView({
    required this.day,
    required this.form,
    required this.private,
    required this.before,
    this.after,
  });

  static CheckInView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInView(
      day: Date.deserialize(deserializer),
      form: CheckInForm.deserialize(deserializer),
      private: TraitHelpers.deserializeVectorPrivateKind(deserializer),
      before: Date.deserialize(deserializer),
      after: TraitHelpers.deserializeOptionDate(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CheckInView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CheckInView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date day;
  final CheckInForm form;
  final List<PrivateKind> private;
  final Date before;
  final Date? after;

  CheckInView copyWith({
    Date? day,
    CheckInForm? form,
    List<PrivateKind>? private,
    Date? before,
    Date? Function()? after,
  }) {
    return CheckInView(
      day: day ?? this.day,
      form: form ?? this.form,
      private: private ?? this.private,
      before: before ?? this.before,
      after: after == null ? this.after : after(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    day.serialize(serializer);
    form.serialize(serializer);
    TraitHelpers.serializeVectorPrivateKind(private, serializer);
    before.serialize(serializer);
    TraitHelpers.serializeOptionDate(after, serializer);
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

    return other is CheckInView
      && day == other.day
      && form == other.form
      && listEquals(private, other.private)
      && before == other.before
      && after == other.after;
  }

  @override
  int get hashCode => Object.hash(
        day,
        form,
        private,
        before,
        after,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'form: $form, '
        'private: $private, '
        'before: $before, '
        'after: $after'
        ')';
      return true;
    }());

    return fullString ?? 'CheckInView';
  }
}
