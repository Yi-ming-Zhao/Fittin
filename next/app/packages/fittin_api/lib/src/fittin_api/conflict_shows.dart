// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ConflictShows {
  const ConflictShows();

  void serialize(BinarySerializer serializer);

  static ConflictShows deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ConflictShowsNothing.load(deserializer);
      case 1: return ConflictShowsSet.load(deserializer);
      case 2: return ConflictShowsNote.load(deserializer);
      case 3: return ConflictShowsActiveProgram.load(deserializer);
      case 4: return ConflictShowsProgram.load(deserializer);
      case 5: return ConflictShowsExercise.load(deserializer);
      case 6: return ConflictShowsGym.load(deserializer);
      case 7: return ConflictShowsPalette.load(deserializer);
      case 8: return ConflictShowsMeasurement.load(deserializer);
      case 9: return ConflictShowsCardio.load(deserializer);
      case 10: return ConflictShowsActivity.load(deserializer);
      default: throw Exception('Unknown variant index for ConflictShows: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ConflictShows bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ConflictShows.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ConflictShowsNothing extends ConflictShows {
  const ConflictShowsNothing(
  ) : super();

  static ConflictShowsNothing load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsNothing(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsNothing;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsNothing';
  }
}

@immutable
class ConflictShowsSet extends ConflictShows {
  const ConflictShowsSet({
    required this.done,
    required this.timed,
  }) : super();

  static ConflictShowsSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsSet(
      done: DoneSet.deserialize(deserializer),
      timed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final DoneSet done;
  final bool timed;

  ConflictShowsSet copyWith({
    DoneSet? done,
    bool? timed,
  }) {
    return ConflictShowsSet(
      done: done ?? this.done,
      timed: timed ?? this.timed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    done.serialize(serializer);
    serializer.serializeBool(timed);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsSet
      && done == other.done
      && timed == other.timed;
  }

  @override
  int get hashCode => Object.hash(
        done,
        timed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'done: $done, '
        'timed: $timed'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsSet';
  }
}

@immutable
class ConflictShowsNote extends ConflictShows {
  const ConflictShowsNote({
    required this.text,
  }) : super();

  static ConflictShowsNote load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsNote(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  ConflictShowsNote copyWith({
    String? text,
  }) {
    return ConflictShowsNote(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsNote
      && text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsNote';
  }
}

@immutable
class ConflictShowsActiveProgram extends ConflictShows {
  const ConflictShowsActiveProgram({
    required this.name,
  }) : super();

  static ConflictShowsActiveProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsActiveProgram(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictShowsActiveProgram copyWith({
    String? name,
  }) {
    return ConflictShowsActiveProgram(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsActiveProgram
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsActiveProgram';
  }
}

@immutable
class ConflictShowsProgram extends ConflictShows {
  const ConflictShowsProgram({
    required this.name,
    required this.weeks,
    required this.days,
  }) : super();

  static ConflictShowsProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsProgram(
      name: deserializer.deserializeString(),
      weeks: deserializer.deserializeUint32(),
      days: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final int weeks;
  final int days;

  ConflictShowsProgram copyWith({
    String? name,
    int? weeks,
    int? days,
  }) {
    return ConflictShowsProgram(
      name: name ?? this.name,
      weeks: weeks ?? this.weeks,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(name);
    serializer.serializeUint32(weeks);
    serializer.serializeUint32(days);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsProgram
      && name == other.name
      && weeks == other.weeks
      && days == other.days;
  }

  @override
  int get hashCode => Object.hash(
        name,
        weeks,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'weeks: $weeks, '
        'days: $days'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsProgram';
  }
}

@immutable
class ConflictShowsExercise extends ConflictShows {
  const ConflictShowsExercise({
    required this.name,
  }) : super();

  static ConflictShowsExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsExercise(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictShowsExercise copyWith({
    String? name,
  }) {
    return ConflictShowsExercise(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsExercise
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsExercise';
  }
}

@immutable
class ConflictShowsGym extends ConflictShows {
  const ConflictShowsGym({
    required this.name,
    required this.bars,
  }) : super();

  static ConflictShowsGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsGym(
      name: deserializer.deserializeString(),
      bars: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final List<String> bars;

  ConflictShowsGym copyWith({
    String? name,
    List<String>? bars,
  }) {
    return ConflictShowsGym(
      name: name ?? this.name,
      bars: bars ?? this.bars,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.serializeString(name);
    TraitHelpers.serializeVectorStr(bars, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsGym
      && name == other.name
      && listEquals(bars, other.bars);
  }

  @override
  int get hashCode => Object.hash(
        name,
        bars,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'bars: $bars'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsGym';
  }
}

@immutable
class ConflictShowsPalette extends ConflictShows {
  const ConflictShowsPalette({
    required this.name,
    required this.colors,
  }) : super();

  static ConflictShowsPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsPalette(
      name: deserializer.deserializeString(),
      colors: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;
  final List<String> colors;

  ConflictShowsPalette copyWith({
    String? name,
    List<String>? colors,
  }) {
    return ConflictShowsPalette(
      name: name ?? this.name,
      colors: colors ?? this.colors,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeString(name);
    TraitHelpers.serializeVectorStr(colors, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsPalette
      && name == other.name
      && listEquals(colors, other.colors);
  }

  @override
  int get hashCode => Object.hash(
        name,
        colors,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'colors: $colors'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsPalette';
  }
}

@immutable
class ConflictShowsMeasurement extends ConflictShows {
  const ConflictShowsMeasurement({
    required this.at,
    this.weight,
    required this.weightUnit,
    this.bodyFat,
    this.waist,
    required this.waistUnit,
    required this.note,
  }) : super();

  static ConflictShowsMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsMeasurement(
      at: deserializer.deserializeFloat64(),
      weight: TraitHelpers.deserializeOptionF64(deserializer),
      weightUnit: WeightUnit.deserialize(deserializer),
      bodyFat: TraitHelpers.deserializeOptionF64(deserializer),
      waist: TraitHelpers.deserializeOptionF64(deserializer),
      waistUnit: LengthUnit.deserialize(deserializer),
      note: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double at;
  final double? weight;
  final WeightUnit weightUnit;
  final double? bodyFat;
  final double? waist;
  final LengthUnit waistUnit;
  final String note;

  ConflictShowsMeasurement copyWith({
    double? at,
    double? Function()? weight,
    WeightUnit? weightUnit,
    double? Function()? bodyFat,
    double? Function()? waist,
    LengthUnit? waistUnit,
    String? note,
  }) {
    return ConflictShowsMeasurement(
      at: at ?? this.at,
      weight: weight == null ? this.weight : weight(),
      weightUnit: weightUnit ?? this.weightUnit,
      bodyFat: bodyFat == null ? this.bodyFat : bodyFat(),
      waist: waist == null ? this.waist : waist(),
      waistUnit: waistUnit ?? this.waistUnit,
      note: note ?? this.note,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeFloat64(at);
    TraitHelpers.serializeOptionF64(weight, serializer);
    weightUnit.serialize(serializer);
    TraitHelpers.serializeOptionF64(bodyFat, serializer);
    TraitHelpers.serializeOptionF64(waist, serializer);
    waistUnit.serialize(serializer);
    serializer.serializeString(note);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsMeasurement
      && at == other.at
      && weight == other.weight
      && weightUnit == other.weightUnit
      && bodyFat == other.bodyFat
      && waist == other.waist
      && waistUnit == other.waistUnit
      && note == other.note;
  }

  @override
  int get hashCode => Object.hash(
        at,
        weight,
        weightUnit,
        bodyFat,
        waist,
        waistUnit,
        note,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'weight: $weight, '
        'weightUnit: $weightUnit, '
        'bodyFat: $bodyFat, '
        'waist: $waist, '
        'waistUnit: $waistUnit, '
        'note: $note'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsMeasurement';
  }
}

@immutable
class ConflictShowsCardio extends ConflictShows {
  const ConflictShowsCardio({
    required this.card,
    required this.note,
  }) : super();

  static ConflictShowsCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsCardio(
      card: CardioCard.deserialize(deserializer),
      note: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioCard card;
  final String note;

  ConflictShowsCardio copyWith({
    CardioCard? card,
    String? note,
  }) {
    return ConflictShowsCardio(
      card: card ?? this.card,
      note: note ?? this.note,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    card.serialize(serializer);
    serializer.serializeString(note);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsCardio
      && card == other.card
      && note == other.note;
  }

  @override
  int get hashCode => Object.hash(
        card,
        note,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'card: $card, '
        'note: $note'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsCardio';
  }
}

@immutable
class ConflictShowsActivity extends ConflictShows {
  const ConflictShowsActivity({
    required this.name,
  }) : super();

  static ConflictShowsActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictShowsActivity(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  ConflictShowsActivity copyWith({
    String? name,
  }) {
    return ConflictShowsActivity(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConflictShowsActivity
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictShowsActivity';
  }
}
