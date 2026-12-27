// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ClipFound {
  const ClipFound();

  void serialize(BinarySerializer serializer);

  static ClipFound deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ClipFoundFresh.load(deserializer);
      case 1: return ClipFoundThere.load(deserializer);
      case 2: return ClipFoundNoSet.load(deserializer);
      case 3: return ClipFoundUnreadable.load(deserializer);
      default: throw Exception('Unknown variant index for ClipFound: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ClipFound bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ClipFound.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ClipFoundFresh extends ClipFound {
  const ClipFoundFresh(
  ) : super();

  static ClipFoundFresh load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipFoundFresh(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ClipFoundFresh;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'ClipFoundFresh';
  }
}

@immutable
class ClipFoundThere extends ClipFound {
  const ClipFoundThere(
  ) : super();

  static ClipFoundThere load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipFoundThere(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ClipFoundThere;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'ClipFoundThere';
  }
}

@immutable
class ClipFoundNoSet extends ClipFound {
  const ClipFoundNoSet(
  ) : super();

  static ClipFoundNoSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipFoundNoSet(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ClipFoundNoSet;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'ClipFoundNoSet';
  }
}

@immutable
class ClipFoundUnreadable extends ClipFound {
  const ClipFoundUnreadable(
  ) : super();

  static ClipFoundUnreadable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipFoundUnreadable(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ClipFoundUnreadable;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'ClipFoundUnreadable';
  }
}
