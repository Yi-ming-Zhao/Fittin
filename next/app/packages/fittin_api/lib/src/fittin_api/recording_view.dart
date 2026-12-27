// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RecordingView {
  const RecordingView({
    required this.card,
    required this.gps,
    required this.tempo,
    required this.autoPause,
    required this.elapsed,
    this.pace,
    this.speed,
    this.paceNow,
    this.speedNow,
    this.accuracy,
    required this.laps,
    required this.lap,
    this.record,
  });

  static RecordingView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingView(
      card: RecordingCard.deserialize(deserializer),
      gps: deserializer.deserializeBool(),
      tempo: Tempo.deserialize(deserializer),
      autoPause: deserializer.deserializeBool(),
      elapsed: deserializer.deserializeFloat64(),
      pace: TraitHelpers.deserializeOptionF64(deserializer),
      speed: TraitHelpers.deserializeOptionF64(deserializer),
      paceNow: TraitHelpers.deserializeOptionF64(deserializer),
      speedNow: TraitHelpers.deserializeOptionF64(deserializer),
      accuracy: TraitHelpers.deserializeOptionF64(deserializer),
      laps: TraitHelpers.deserializeVectorLapView(deserializer),
      lap: LapView.deserialize(deserializer),
      record: TraitHelpers.deserializeOptionCardioRecordView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RecordingView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RecordingView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final RecordingCard card;
  final bool gps;
  final Tempo tempo;
  final bool autoPause;
  final double elapsed;
  final double? pace;
  final double? speed;
  final double? paceNow;
  final double? speedNow;
  final double? accuracy;
  final List<LapView> laps;
  final LapView lap;
  final CardioRecordView? record;

  RecordingView copyWith({
    RecordingCard? card,
    bool? gps,
    Tempo? tempo,
    bool? autoPause,
    double? elapsed,
    double? Function()? pace,
    double? Function()? speed,
    double? Function()? paceNow,
    double? Function()? speedNow,
    double? Function()? accuracy,
    List<LapView>? laps,
    LapView? lap,
    CardioRecordView? Function()? record,
  }) {
    return RecordingView(
      card: card ?? this.card,
      gps: gps ?? this.gps,
      tempo: tempo ?? this.tempo,
      autoPause: autoPause ?? this.autoPause,
      elapsed: elapsed ?? this.elapsed,
      pace: pace == null ? this.pace : pace(),
      speed: speed == null ? this.speed : speed(),
      paceNow: paceNow == null ? this.paceNow : paceNow(),
      speedNow: speedNow == null ? this.speedNow : speedNow(),
      accuracy: accuracy == null ? this.accuracy : accuracy(),
      laps: laps ?? this.laps,
      lap: lap ?? this.lap,
      record: record == null ? this.record : record(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    card.serialize(serializer);
    serializer.serializeBool(gps);
    tempo.serialize(serializer);
    serializer.serializeBool(autoPause);
    serializer.serializeFloat64(elapsed);
    TraitHelpers.serializeOptionF64(pace, serializer);
    TraitHelpers.serializeOptionF64(speed, serializer);
    TraitHelpers.serializeOptionF64(paceNow, serializer);
    TraitHelpers.serializeOptionF64(speedNow, serializer);
    TraitHelpers.serializeOptionF64(accuracy, serializer);
    TraitHelpers.serializeVectorLapView(laps, serializer);
    lap.serialize(serializer);
    TraitHelpers.serializeOptionCardioRecordView(record, serializer);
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

    return other is RecordingView
      && card == other.card
      && gps == other.gps
      && tempo == other.tempo
      && autoPause == other.autoPause
      && elapsed == other.elapsed
      && pace == other.pace
      && speed == other.speed
      && paceNow == other.paceNow
      && speedNow == other.speedNow
      && accuracy == other.accuracy
      && listEquals(laps, other.laps)
      && lap == other.lap
      && record == other.record;
  }

  @override
  int get hashCode => Object.hash(
        card,
        gps,
        tempo,
        autoPause,
        elapsed,
        pace,
        speed,
        paceNow,
        speedNow,
        accuracy,
        laps,
        lap,
        record,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'card: $card, '
        'gps: $gps, '
        'tempo: $tempo, '
        'autoPause: $autoPause, '
        'elapsed: $elapsed, '
        'pace: $pace, '
        'speed: $speed, '
        'paceNow: $paceNow, '
        'speedNow: $speedNow, '
        'accuracy: $accuracy, '
        'laps: $laps, '
        'lap: $lap, '
        'record: $record'
        ')';
      return true;
    }());

    return fullString ?? 'RecordingView';
  }
}
