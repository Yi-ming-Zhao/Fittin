// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Synced {
  const Synced({
    required this.more,
    required this.changed,
  });

  static Synced deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Synced(
      more: deserializer.deserializeBool(),
      changed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Synced bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Synced.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final bool more;
  final bool changed;

  Synced copyWith({
    bool? more,
    bool? changed,
  }) {
    return Synced(
      more: more ?? this.more,
      changed: changed ?? this.changed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeBool(more);
    serializer.serializeBool(changed);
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

    return other is Synced
      && more == other.more
      && changed == other.changed;
  }

  @override
  int get hashCode => Object.hash(
        more,
        changed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'more: $more, '
        'changed: $changed'
        ')';
      return true;
    }());

    return fullString ?? 'Synced';
  }
}
