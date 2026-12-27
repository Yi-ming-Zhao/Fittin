// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DraftCard {
  const DraftCard({
    required this.id,
    required this.name,
    required this.changedAt,
  });

  static DraftCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DraftCard(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      changedAt: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DraftCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DraftCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final double changedAt;

  DraftCard copyWith({
    String? id,
    String? name,
    double? changedAt,
  }) {
    return DraftCard(
      id: id ?? this.id,
      name: name ?? this.name,
      changedAt: changedAt ?? this.changedAt,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeFloat64(changedAt);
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

    return other is DraftCard
      && id == other.id
      && name == other.name
      && changedAt == other.changedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        changedAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'changedAt: $changedAt'
        ')';
      return true;
    }());

    return fullString ?? 'DraftCard';
  }
}
