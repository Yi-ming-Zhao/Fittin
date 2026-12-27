// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioActivityForm {
  const CardioActivityForm({
    required this.nameEn,
    required this.nameZh,
    required this.icon,
    required this.gps,
    required this.required,
    required this.optional,
  });

  static CardioActivityForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioActivityForm(
      nameEn: deserializer.deserializeString(),
      nameZh: deserializer.deserializeString(),
      icon: CardioIcon.deserialize(deserializer),
      gps: deserializer.deserializeBool(),
      required: TraitHelpers.deserializeVectorCardioMetric(deserializer),
      optional: TraitHelpers.deserializeVectorCardioMetric(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioActivityForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioActivityForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String nameEn;
  final String nameZh;
  final CardioIcon icon;
  final bool gps;
  final List<CardioMetric> required;
  final List<CardioMetric> optional;

  CardioActivityForm copyWith({
    String? nameEn,
    String? nameZh,
    CardioIcon? icon,
    bool? gps,
    List<CardioMetric>? required,
    List<CardioMetric>? optional,
  }) {
    return CardioActivityForm(
      nameEn: nameEn ?? this.nameEn,
      nameZh: nameZh ?? this.nameZh,
      icon: icon ?? this.icon,
      gps: gps ?? this.gps,
      required: required ?? this.required,
      optional: optional ?? this.optional,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(nameEn);
    serializer.serializeString(nameZh);
    icon.serialize(serializer);
    serializer.serializeBool(gps);
    TraitHelpers.serializeVectorCardioMetric(required, serializer);
    TraitHelpers.serializeVectorCardioMetric(optional, serializer);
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

    return other is CardioActivityForm
      && nameEn == other.nameEn
      && nameZh == other.nameZh
      && icon == other.icon
      && gps == other.gps
      && listEquals(required, other.required)
      && listEquals(optional, other.optional);
  }

  @override
  int get hashCode => Object.hash(
        nameEn,
        nameZh,
        icon,
        gps,
        required,
        optional,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'nameEn: $nameEn, '
        'nameZh: $nameZh, '
        'icon: $icon, '
        'gps: $gps, '
        'required: $required, '
        'optional: $optional'
        ')';
      return true;
    }());

    return fullString ?? 'CardioActivityForm';
  }
}
