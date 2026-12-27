// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChangeRow {
  const ChangeRow({
    required this.label,
    this.before,
    this.after,
  });

  static ChangeRow deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRow(
      label: ChangeLabel.deserialize(deserializer),
      before: TraitHelpers.deserializeOptionChangeValue(deserializer),
      after: TraitHelpers.deserializeOptionChangeValue(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChangeRow bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChangeRow.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ChangeLabel label;
  final ChangeValue? before;
  final ChangeValue? after;

  ChangeRow copyWith({
    ChangeLabel? label,
    ChangeValue? Function()? before,
    ChangeValue? Function()? after,
  }) {
    return ChangeRow(
      label: label ?? this.label,
      before: before == null ? this.before : before(),
      after: after == null ? this.after : after(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    label.serialize(serializer);
    TraitHelpers.serializeOptionChangeValue(before, serializer);
    TraitHelpers.serializeOptionChangeValue(after, serializer);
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

    return other is ChangeRow
      && label == other.label
      && before == other.before
      && after == other.after;
  }

  @override
  int get hashCode => Object.hash(
        label,
        before,
        after,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'label: $label, '
        'before: $before, '
        'after: $after'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeRow';
  }
}
