// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RouteMapView {
  const RouteMapView({
    required this.lat,
    required this.lon,
    required this.zoom,
    required this.leastZoom,
    required this.mostZoom,
    required this.width,
    required this.height,
    required this.lines,
    required this.start,
    required this.finish,
  });

  static RouteMapView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RouteMapView(
      lat: deserializer.deserializeFloat64(),
      lon: deserializer.deserializeFloat64(),
      zoom: deserializer.deserializeUint32(),
      leastZoom: deserializer.deserializeUint32(),
      mostZoom: deserializer.deserializeUint32(),
      width: deserializer.deserializeFloat64(),
      height: deserializer.deserializeFloat64(),
      lines: TraitHelpers.deserializeVectorVectorRoutePlace(deserializer),
      start: RoutePlace.deserialize(deserializer),
      finish: RoutePlace.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RouteMapView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RouteMapView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double lat;
  final double lon;
  final int zoom;
  final int leastZoom;
  final int mostZoom;
  final double width;
  final double height;
  final List<List<RoutePlace>> lines;
  final RoutePlace start;
  final RoutePlace finish;

  RouteMapView copyWith({
    double? lat,
    double? lon,
    int? zoom,
    int? leastZoom,
    int? mostZoom,
    double? width,
    double? height,
    List<List<RoutePlace>>? lines,
    RoutePlace? start,
    RoutePlace? finish,
  }) {
    return RouteMapView(
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      zoom: zoom ?? this.zoom,
      leastZoom: leastZoom ?? this.leastZoom,
      mostZoom: mostZoom ?? this.mostZoom,
      width: width ?? this.width,
      height: height ?? this.height,
      lines: lines ?? this.lines,
      start: start ?? this.start,
      finish: finish ?? this.finish,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(lat);
    serializer.serializeFloat64(lon);
    serializer.serializeUint32(zoom);
    serializer.serializeUint32(leastZoom);
    serializer.serializeUint32(mostZoom);
    serializer.serializeFloat64(width);
    serializer.serializeFloat64(height);
    TraitHelpers.serializeVectorVectorRoutePlace(lines, serializer);
    start.serialize(serializer);
    finish.serialize(serializer);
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

    return other is RouteMapView
      && lat == other.lat
      && lon == other.lon
      && zoom == other.zoom
      && leastZoom == other.leastZoom
      && mostZoom == other.mostZoom
      && width == other.width
      && height == other.height
      && listEquals(lines, other.lines)
      && start == other.start
      && finish == other.finish;
  }

  @override
  int get hashCode => Object.hash(
        lat,
        lon,
        zoom,
        leastZoom,
        mostZoom,
        width,
        height,
        lines,
        start,
        finish,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lat: $lat, '
        'lon: $lon, '
        'zoom: $zoom, '
        'leastZoom: $leastZoom, '
        'mostZoom: $mostZoom, '
        'width: $width, '
        'height: $height, '
        'lines: $lines, '
        'start: $start, '
        'finish: $finish'
        ')';
      return true;
    }());

    return fullString ?? 'RouteMapView';
  }
}
