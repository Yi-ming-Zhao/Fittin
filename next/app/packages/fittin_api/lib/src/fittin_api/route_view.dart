// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RouteView {
  const RouteView({
    required this.width,
    required this.height,
    required this.lines,
    required this.start,
    required this.finish,
    required this.kilometres,
  });

  static RouteView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RouteView(
      width: deserializer.deserializeFloat64(),
      height: deserializer.deserializeFloat64(),
      lines: TraitHelpers.deserializeVectorVectorRoutePlace(deserializer),
      start: RoutePlace.deserialize(deserializer),
      finish: RoutePlace.deserialize(deserializer),
      kilometres: TraitHelpers.deserializeVectorRouteMark(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RouteView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RouteView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double width;
  final double height;
  final List<List<RoutePlace>> lines;
  final RoutePlace start;
  final RoutePlace finish;
  final List<RouteMark> kilometres;

  RouteView copyWith({
    double? width,
    double? height,
    List<List<RoutePlace>>? lines,
    RoutePlace? start,
    RoutePlace? finish,
    List<RouteMark>? kilometres,
  }) {
    return RouteView(
      width: width ?? this.width,
      height: height ?? this.height,
      lines: lines ?? this.lines,
      start: start ?? this.start,
      finish: finish ?? this.finish,
      kilometres: kilometres ?? this.kilometres,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(width);
    serializer.serializeFloat64(height);
    TraitHelpers.serializeVectorVectorRoutePlace(lines, serializer);
    start.serialize(serializer);
    finish.serialize(serializer);
    TraitHelpers.serializeVectorRouteMark(kilometres, serializer);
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

    return other is RouteView
      && width == other.width
      && height == other.height
      && listEquals(lines, other.lines)
      && start == other.start
      && finish == other.finish
      && listEquals(kilometres, other.kilometres);
  }

  @override
  int get hashCode => Object.hash(
        width,
        height,
        lines,
        start,
        finish,
        kilometres,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'width: $width, '
        'height: $height, '
        'lines: $lines, '
        'start: $start, '
        'finish: $finish, '
        'kilometres: $kilometres'
        ')';
      return true;
    }());

    return fullString ?? 'RouteView';
  }
}
