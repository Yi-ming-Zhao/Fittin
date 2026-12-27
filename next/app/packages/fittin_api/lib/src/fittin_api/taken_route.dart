// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TakenRoute {
  const TakenRoute();

  void serialize(BinarySerializer serializer);

  static TakenRoute deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TakenRouteAdded.load(deserializer);
      case 1: return TakenRouteMade.load(deserializer);
      case 2: return TakenRouteHere.load(deserializer);
      case 3: return TakenRouteDamaged.load(deserializer);
      default: throw Exception('Unknown variant index for TakenRoute: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TakenRoute bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TakenRoute.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TakenRouteAdded extends TakenRoute {
  const TakenRouteAdded({
    required this.record,
  }) : super();

  static TakenRouteAdded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TakenRouteAdded(
      record: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String record;

  TakenRouteAdded copyWith({
    String? record,
  }) {
    return TakenRouteAdded(
      record: record ?? this.record,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(record);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TakenRouteAdded
      && record == other.record;
  }

  @override
  int get hashCode => record.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record'
        ')';
      return true;
    }());

    return fullString ?? 'TakenRouteAdded';
  }
}

@immutable
class TakenRouteMade extends TakenRoute {
  const TakenRouteMade({
    required this.record,
  }) : super();

  static TakenRouteMade load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TakenRouteMade(
      record: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String record;

  TakenRouteMade copyWith({
    String? record,
  }) {
    return TakenRouteMade(
      record: record ?? this.record,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(record);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TakenRouteMade
      && record == other.record;
  }

  @override
  int get hashCode => record.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record'
        ')';
      return true;
    }());

    return fullString ?? 'TakenRouteMade';
  }
}

@immutable
class TakenRouteHere extends TakenRoute {
  const TakenRouteHere({
    required this.record,
  }) : super();

  static TakenRouteHere load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TakenRouteHere(
      record: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String record;

  TakenRouteHere copyWith({
    String? record,
  }) {
    return TakenRouteHere(
      record: record ?? this.record,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(record);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TakenRouteHere
      && record == other.record;
  }

  @override
  int get hashCode => record.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record'
        ')';
      return true;
    }());

    return fullString ?? 'TakenRouteHere';
  }
}

@immutable
class TakenRouteDamaged extends TakenRoute {
  const TakenRouteDamaged(
  ) : super();

  static TakenRouteDamaged load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TakenRouteDamaged(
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

    return other is TakenRouteDamaged;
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

    return fullString ?? 'TakenRouteDamaged';
  }
}
