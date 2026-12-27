// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Tempo {
  const Tempo();

  void serialize(BinarySerializer serializer);

  static Tempo deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TempoKmPerHour.load(deserializer);
      case 1: return TempoPerKm.load(deserializer);
      case 2: return TempoPer500m.load(deserializer);
      case 3: return TempoPer100m.load(deserializer);
      default: throw Exception('Unknown variant index for Tempo: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Tempo bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Tempo.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TempoKmPerHour extends Tempo {
  const TempoKmPerHour(
  ) : super();

  static TempoKmPerHour load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TempoKmPerHour(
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

    return other is TempoKmPerHour;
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

    return fullString ?? 'TempoKmPerHour';
  }
}

@immutable
class TempoPerKm extends Tempo {
  const TempoPerKm(
  ) : super();

  static TempoPerKm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TempoPerKm(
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

    return other is TempoPerKm;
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

    return fullString ?? 'TempoPerKm';
  }
}

@immutable
class TempoPer500m extends Tempo {
  const TempoPer500m(
  ) : super();

  static TempoPer500m load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TempoPer500m(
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

    return other is TempoPer500m;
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

    return fullString ?? 'TempoPer500m';
  }
}

@immutable
class TempoPer100m extends Tempo {
  const TempoPer100m(
  ) : super();

  static TempoPer100m load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TempoPer100m(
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

    return other is TempoPer100m;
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

    return fullString ?? 'TempoPer100m';
  }
}
