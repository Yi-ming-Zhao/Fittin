// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioActivityView {
  const CardioActivityView({
    required this.id,
    required this.name,
    required this.icon,
    required this.gps,
    required this.tempo,
    required this.own,
    required this.deleted,
    required this.fields,
    required this.form,
    this.lastAt,
  });

  static CardioActivityView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioActivityView(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      icon: CardioIcon.deserialize(deserializer),
      gps: deserializer.deserializeBool(),
      tempo: Tempo.deserialize(deserializer),
      own: deserializer.deserializeBool(),
      deleted: deserializer.deserializeBool(),
      fields: TraitHelpers.deserializeVectorMetricField(deserializer),
      form: CardioActivityForm.deserialize(deserializer),
      lastAt: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioActivityView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioActivityView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final CardioIcon icon;
  final bool gps;
  final Tempo tempo;
  final bool own;
  final bool deleted;
  final List<MetricField> fields;
  final CardioActivityForm form;
  final double? lastAt;

  CardioActivityView copyWith({
    String? id,
    String? name,
    CardioIcon? icon,
    bool? gps,
    Tempo? tempo,
    bool? own,
    bool? deleted,
    List<MetricField>? fields,
    CardioActivityForm? form,
    double? Function()? lastAt,
  }) {
    return CardioActivityView(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      gps: gps ?? this.gps,
      tempo: tempo ?? this.tempo,
      own: own ?? this.own,
      deleted: deleted ?? this.deleted,
      fields: fields ?? this.fields,
      form: form ?? this.form,
      lastAt: lastAt == null ? this.lastAt : lastAt(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    icon.serialize(serializer);
    serializer.serializeBool(gps);
    tempo.serialize(serializer);
    serializer.serializeBool(own);
    serializer.serializeBool(deleted);
    TraitHelpers.serializeVectorMetricField(fields, serializer);
    form.serialize(serializer);
    TraitHelpers.serializeOptionF64(lastAt, serializer);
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

    return other is CardioActivityView
      && id == other.id
      && name == other.name
      && icon == other.icon
      && gps == other.gps
      && tempo == other.tempo
      && own == other.own
      && deleted == other.deleted
      && listEquals(fields, other.fields)
      && form == other.form
      && lastAt == other.lastAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        icon,
        gps,
        tempo,
        own,
        deleted,
        fields,
        form,
        lastAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'icon: $icon, '
        'gps: $gps, '
        'tempo: $tempo, '
        'own: $own, '
        'deleted: $deleted, '
        'fields: $fields, '
        'form: $form, '
        'lastAt: $lastAt'
        ')';
      return true;
    }());

    return fullString ?? 'CardioActivityView';
  }
}
