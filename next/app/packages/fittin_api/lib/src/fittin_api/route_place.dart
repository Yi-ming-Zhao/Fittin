// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RoutePlace {
  const RoutePlace({
    required this.x,
    required this.y,
  });

  static RoutePlace deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RoutePlace(
      x: deserializer.deserializeFloat64(),
      y: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RoutePlace bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RoutePlace.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double x;
  final double y;

  RoutePlace copyWith({
    double? x,
    double? y,
  }) {
    return RoutePlace(
      x: x ?? this.x,
      y: y ?? this.y,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(x);
    serializer.serializeFloat64(y);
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

    return other is RoutePlace
      && x == other.x
      && y == other.y;
  }

  @override
  int get hashCode => Object.hash(
        x,
        y,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'x: $x, '
        'y: $y'
        ')';
      return true;
    }());

    return fullString ?? 'RoutePlace';
  }
}
