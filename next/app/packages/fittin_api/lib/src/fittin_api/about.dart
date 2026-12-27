// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class About {
  const About({
    required this.version,
    required this.schema,
    required this.plans,
  });

  static About deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = About(
      version: deserializer.deserializeString(),
      schema: deserializer.deserializeUint32(),
      plans: TraitHelpers.deserializeVectorPlanName(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static About bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = About.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String version;
  final int schema;
  final List<PlanName> plans;

  About copyWith({
    String? version,
    int? schema,
    List<PlanName>? plans,
  }) {
    return About(
      version: version ?? this.version,
      schema: schema ?? this.schema,
      plans: plans ?? this.plans,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(version);
    serializer.serializeUint32(schema);
    TraitHelpers.serializeVectorPlanName(plans, serializer);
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

    return other is About &&
        version == other.version &&
        schema == other.schema &&
        listEquals(plans, other.plans);
  }

  @override
  int get hashCode => Object.hash(
        version,
        schema,
        plans,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'version: $version, '
          'schema: $schema, '
          'plans: $plans'
          ')';
      return true;
    }());

    return fullString ?? 'About';
  }
}
