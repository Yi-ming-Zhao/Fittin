// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RouteToSend {
  const RouteToSend({
    required this.id,
    required this.session,
    required this.parts,
  });

  static RouteToSend deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RouteToSend(
      id: deserializer.deserializeString(),
      session: deserializer.deserializeString(),
      parts: TraitHelpers.deserializeVectorRoutePart(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RouteToSend bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RouteToSend.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String session;
  final List<RoutePart> parts;

  RouteToSend copyWith({
    String? id,
    String? session,
    List<RoutePart>? parts,
  }) {
    return RouteToSend(
      id: id ?? this.id,
      session: session ?? this.session,
      parts: parts ?? this.parts,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(session);
    TraitHelpers.serializeVectorRoutePart(parts, serializer);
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

    return other is RouteToSend
      && id == other.id
      && session == other.session
      && listEquals(parts, other.parts);
  }

  @override
  int get hashCode => Object.hash(
        id,
        session,
        parts,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'session: $session, '
        'parts: $parts'
        ')';
      return true;
    }());

    return fullString ?? 'RouteToSend';
  }
}
