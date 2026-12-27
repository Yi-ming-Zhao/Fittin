// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FileCount {
  const FileCount({
    required this.all,
    required this.added,
  });

  static FileCount deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FileCount(
      all: deserializer.deserializeUint32(),
      added: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FileCount bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FileCount.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int all;
  final int added;

  FileCount copyWith({
    int? all,
    int? added,
  }) {
    return FileCount(
      all: all ?? this.all,
      added: added ?? this.added,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(all);
    serializer.serializeUint32(added);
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

    return other is FileCount
      && all == other.all
      && added == other.added;
  }

  @override
  int get hashCode => Object.hash(
        all,
        added,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'all: $all, '
        'added: $added'
        ')';
      return true;
    }());

    return fullString ?? 'FileCount';
  }
}
