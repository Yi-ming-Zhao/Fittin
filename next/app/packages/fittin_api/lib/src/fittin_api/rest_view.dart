// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RestView {
  const RestView({
    required this.set,
    required this.entry,
    required this.since,
    this.planned,
  });

  static RestView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RestView(
      set: deserializer.deserializeString(),
      entry: deserializer.deserializeString(),
      since: deserializer.deserializeFloat64(),
      planned: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RestView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RestView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String set;
  final String entry;
  final double since;
  final int? planned;

  RestView copyWith({
    String? set,
    String? entry,
    double? since,
    int? Function()? planned,
  }) {
    return RestView(
      set: set ?? this.set,
      entry: entry ?? this.entry,
      since: since ?? this.since,
      planned: planned == null ? this.planned : planned(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(set);
    serializer.serializeString(entry);
    serializer.serializeFloat64(since);
    TraitHelpers.serializeOptionU32(planned, serializer);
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

    return other is RestView &&
        set == other.set &&
        entry == other.entry &&
        since == other.since &&
        planned == other.planned;
  }

  @override
  int get hashCode => Object.hash(
        set,
        entry,
        since,
        planned,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'set: $set, '
          'entry: $entry, '
          'since: $since, '
          'planned: $planned'
          ')';
      return true;
    }());

    return fullString ?? 'RestView';
  }
}
