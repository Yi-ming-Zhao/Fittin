// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CheckInForm {
  const CheckInForm({
    this.sleepQuality,
    this.energy,
    this.recovery,
    this.discomfort,
    this.part,
    required this.trigger,
    this.sleepHours,
    this.restingHeartRate,
    this.hrv,
  });

  static CheckInForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInForm(
      sleepQuality: TraitHelpers.deserializeOptionU32(deserializer),
      energy: TraitHelpers.deserializeOptionU32(deserializer),
      recovery: TraitHelpers.deserializeOptionU32(deserializer),
      discomfort: TraitHelpers.deserializeOptionU32(deserializer),
      part: TraitHelpers.deserializeOptionBodyPart(deserializer),
      trigger: deserializer.deserializeString(),
      sleepHours: TraitHelpers.deserializeOptionReading(deserializer),
      restingHeartRate: TraitHelpers.deserializeOptionReading(deserializer),
      hrv: TraitHelpers.deserializeOptionReading(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CheckInForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CheckInForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int? sleepQuality;
  final int? energy;
  final int? recovery;
  final int? discomfort;
  final BodyPart? part;
  final String trigger;
  final Reading? sleepHours;
  final Reading? restingHeartRate;
  final Reading? hrv;

  CheckInForm copyWith({
    int? Function()? sleepQuality,
    int? Function()? energy,
    int? Function()? recovery,
    int? Function()? discomfort,
    BodyPart? Function()? part,
    String? trigger,
    Reading? Function()? sleepHours,
    Reading? Function()? restingHeartRate,
    Reading? Function()? hrv,
  }) {
    return CheckInForm(
      sleepQuality: sleepQuality == null ? this.sleepQuality : sleepQuality(),
      energy: energy == null ? this.energy : energy(),
      recovery: recovery == null ? this.recovery : recovery(),
      discomfort: discomfort == null ? this.discomfort : discomfort(),
      part: part == null ? this.part : part(),
      trigger: trigger ?? this.trigger,
      sleepHours: sleepHours == null ? this.sleepHours : sleepHours(),
      restingHeartRate: restingHeartRate == null ? this.restingHeartRate : restingHeartRate(),
      hrv: hrv == null ? this.hrv : hrv(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionU32(sleepQuality, serializer);
    TraitHelpers.serializeOptionU32(energy, serializer);
    TraitHelpers.serializeOptionU32(recovery, serializer);
    TraitHelpers.serializeOptionU32(discomfort, serializer);
    TraitHelpers.serializeOptionBodyPart(part, serializer);
    serializer.serializeString(trigger);
    TraitHelpers.serializeOptionReading(sleepHours, serializer);
    TraitHelpers.serializeOptionReading(restingHeartRate, serializer);
    TraitHelpers.serializeOptionReading(hrv, serializer);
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

    return other is CheckInForm
      && sleepQuality == other.sleepQuality
      && energy == other.energy
      && recovery == other.recovery
      && discomfort == other.discomfort
      && part == other.part
      && trigger == other.trigger
      && sleepHours == other.sleepHours
      && restingHeartRate == other.restingHeartRate
      && hrv == other.hrv;
  }

  @override
  int get hashCode => Object.hash(
        sleepQuality,
        energy,
        recovery,
        discomfort,
        part,
        trigger,
        sleepHours,
        restingHeartRate,
        hrv,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'sleepQuality: $sleepQuality, '
        'energy: $energy, '
        'recovery: $recovery, '
        'discomfort: $discomfort, '
        'part: $part, '
        'trigger: $trigger, '
        'sleepHours: $sleepHours, '
        'restingHeartRate: $restingHeartRate, '
        'hrv: $hrv'
        ')';
      return true;
    }());

    return fullString ?? 'CheckInForm';
  }
}
