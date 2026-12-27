// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class YearPhase {
  const YearPhase({
    required this.id,
    required this.name,
    required this.first,
    required this.last,
    required this.days,
    this.program,
    required this.sessions,
    required this.toCome,
    required this.over,
  });

  static YearPhase deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearPhase(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      days: deserializer.deserializeUint32(),
      program: TraitHelpers.deserializeOptionPlanName(deserializer),
      sessions: TraitHelpers.deserializeVectorYearSession(deserializer),
      toCome: deserializer.deserializeBool(),
      over: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static YearPhase bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = YearPhase.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final Date first;
  final Date last;
  final int days;
  final PlanName? program;
  final List<YearSession> sessions;
  final bool toCome;
  final bool over;

  YearPhase copyWith({
    String? id,
    String? name,
    Date? first,
    Date? last,
    int? days,
    PlanName? Function()? program,
    List<YearSession>? sessions,
    bool? toCome,
    bool? over,
  }) {
    return YearPhase(
      id: id ?? this.id,
      name: name ?? this.name,
      first: first ?? this.first,
      last: last ?? this.last,
      days: days ?? this.days,
      program: program == null ? this.program : program(),
      sessions: sessions ?? this.sessions,
      toCome: toCome ?? this.toCome,
      over: over ?? this.over,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    first.serialize(serializer);
    last.serialize(serializer);
    serializer.serializeUint32(days);
    TraitHelpers.serializeOptionPlanName(program, serializer);
    TraitHelpers.serializeVectorYearSession(sessions, serializer);
    serializer.serializeBool(toCome);
    serializer.serializeBool(over);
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

    return other is YearPhase
      && id == other.id
      && name == other.name
      && first == other.first
      && last == other.last
      && days == other.days
      && program == other.program
      && listEquals(sessions, other.sessions)
      && toCome == other.toCome
      && over == other.over;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        first,
        last,
        days,
        program,
        sessions,
        toCome,
        over,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'first: $first, '
        'last: $last, '
        'days: $days, '
        'program: $program, '
        'sessions: $sessions, '
        'toCome: $toCome, '
        'over: $over'
        ')';
      return true;
    }());

    return fullString ?? 'YearPhase';
  }
}
