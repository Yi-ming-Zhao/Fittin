// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RouteMark {
  const RouteMark({
    required this.km,
    required this.place,
  });

  static RouteMark deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RouteMark(
      km: deserializer.deserializeUint32(),
      place: RoutePlace.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RouteMark bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RouteMark.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int km;
  final RoutePlace place;

  RouteMark copyWith({
    int? km,
    RoutePlace? place,
  }) {
    return RouteMark(
      km: km ?? this.km,
      place: place ?? this.place,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(km);
    place.serialize(serializer);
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

    return other is RouteMark
      && km == other.km
      && place == other.place;
  }

  @override
  int get hashCode => Object.hash(
        km,
        place,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'km: $km, '
        'place: $place'
        ')';
      return true;
    }());

    return fullString ?? 'RouteMark';
  }
}
