// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';
class TraitHelpers {
  static void serializeVectorPlanName(List<PlanName> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlanName> deserializeVectorPlanName(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlanName.deserialize(deserializer));
  }

  static void serializeVectorPlateCount(List<PlateCount> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlateCount> deserializeVectorPlateCount(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlateCount.deserialize(deserializer));
  }

}

