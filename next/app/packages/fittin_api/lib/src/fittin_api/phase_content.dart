// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class PhaseContent {
  const PhaseContent();

  void serialize(BinarySerializer serializer);

  static PhaseContent deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return PhaseContentProgram.load(deserializer);
      case 1: return PhaseContentDays.load(deserializer);
      default: throw Exception('Unknown variant index for PhaseContent: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static PhaseContent bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PhaseContent.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class PhaseContentProgram extends PhaseContent {
  const PhaseContentProgram({
    required this.program,
    required this.weeks,
    required this.everyDays,
  }) : super();

  static PhaseContentProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PhaseContentProgram(
      program: deserializer.deserializeString(),
      weeks: deserializer.deserializeUint32(),
      everyDays: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;
  final int weeks;
  final int everyDays;

  PhaseContentProgram copyWith({
    String? program,
    int? weeks,
    int? everyDays,
  }) {
    return PhaseContentProgram(
      program: program ?? this.program,
      weeks: weeks ?? this.weeks,
      everyDays: everyDays ?? this.everyDays,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(program);
    serializer.serializeUint32(weeks);
    serializer.serializeUint32(everyDays);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PhaseContentProgram
      && program == other.program
      && weeks == other.weeks
      && everyDays == other.everyDays;
  }

  @override
  int get hashCode => Object.hash(
        program,
        weeks,
        everyDays,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'weeks: $weeks, '
        'everyDays: $everyDays'
        ')';
      return true;
    }());

    return fullString ?? 'PhaseContentProgram';
  }
}

@immutable
class PhaseContentDays extends PhaseContent {
  const PhaseContentDays({
    required this.days,
  }) : super();

  static PhaseContentDays load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PhaseContentDays(
      days: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int days;

  PhaseContentDays copyWith({
    int? days,
  }) {
    return PhaseContentDays(
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeUint32(days);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PhaseContentDays
      && days == other.days;
  }

  @override
  int get hashCode => days.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'days: $days'
        ')';
      return true;
    }());

    return fullString ?? 'PhaseContentDays';
  }
}
