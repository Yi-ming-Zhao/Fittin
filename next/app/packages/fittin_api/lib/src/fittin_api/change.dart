// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Change {
  const Change();

  void serialize(BinarySerializer serializer);

  static Change deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ChangeRecord.load(deserializer);
      case 1: return ChangeClear.load(deserializer);
      case 2: return ChangeAim.load(deserializer);
      case 3: return ChangeAddSet.load(deserializer);
      case 4: return ChangeRemoveSet.load(deserializer);
      case 5: return ChangeAddEntry.load(deserializer);
      case 6: return ChangeRemoveEntry.load(deserializer);
      case 7: return ChangeMove.load(deserializer);
      case 8: return ChangeSwap.load(deserializer);
      case 9: return ChangeSuperset.load(deserializer);
      case 10: return ChangeSkip.load(deserializer);
      case 11: return ChangeNoteWorkout.load(deserializer);
      case 12: return ChangeNoteEntry.load(deserializer);
      case 13: return ChangeNoteSet.load(deserializer);
      case 14: return ChangeStartedAt.load(deserializer);
      case 15: return ChangeFinish.load(deserializer);
      case 16: return ChangeReopen.load(deserializer);
      case 17: return ChangeDiscard.load(deserializer);
      case 18: return ChangeRestore.load(deserializer);
      case 19: return ChangeUndo.load(deserializer);
      case 20: return ChangeSkipSet.load(deserializer);
      case 21: return ChangeRest.load(deserializer);
      case 22: return ChangeRole.load(deserializer);
      case 23: return ChangeDrops.load(deserializer);
      case 24: return ChangeObserve.load(deserializer);
      default: throw Exception('Unknown variant index for Change: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Change bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Change.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ChangeRecord extends Change {
  const ChangeRecord({
    required this.set,
    required this.done,
  }) : super();

  static ChangeRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRecord(
      set: deserializer.deserializeString(),
      done: DoneSet.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final DoneSet done;

  ChangeRecord copyWith({
    String? set,
    DoneSet? done,
  }) {
    return ChangeRecord(
      set: set ?? this.set,
      done: done ?? this.done,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeString(set);
    done.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeRecord
      && set == other.set
      && done == other.done;
  }

  @override
  int get hashCode => Object.hash(
        set,
        done,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'done: $done'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeRecord';
  }
}

@immutable
class ChangeClear extends Change {
  const ChangeClear({
    required this.set,
  }) : super();

  static ChangeClear load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeClear(
      set: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;

  ChangeClear copyWith({
    String? set,
  }) {
    return ChangeClear(
      set: set ?? this.set,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(set);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeClear
      && set == other.set;
  }

  @override
  int get hashCode => set.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeClear';
  }
}

@immutable
class ChangeAim extends Change {
  const ChangeAim({
    required this.set,
    this.weight,
    this.reps,
  }) : super();

  static ChangeAim load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeAim(
      set: deserializer.deserializeString(),
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      reps: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final Weight? weight;
  final int? reps;

  ChangeAim copyWith({
    String? set,
    Weight? Function()? weight,
    int? Function()? reps,
  }) {
    return ChangeAim(
      set: set ?? this.set,
      weight: weight == null ? this.weight : weight(),
      reps: reps == null ? this.reps : reps(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(set);
    TraitHelpers.serializeOptionWeight(weight, serializer);
    TraitHelpers.serializeOptionU32(reps, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeAim
      && set == other.set
      && weight == other.weight
      && reps == other.reps;
  }

  @override
  int get hashCode => Object.hash(
        set,
        weight,
        reps,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'weight: $weight, '
        'reps: $reps'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeAim';
  }
}

@immutable
class ChangeAddSet extends Change {
  const ChangeAddSet({
    required this.entry,
    required this.set,
    this.after,
    required this.role,
    this.weight,
    this.reps,
  }) : super();

  static ChangeAddSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeAddSet(
      entry: deserializer.deserializeString(),
      set: deserializer.deserializeString(),
      after: TraitHelpers.deserializeOptionStr(deserializer),
      role: Role.deserialize(deserializer),
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      reps: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final String set;
  final String? after;
  final Role role;
  final Weight? weight;
  final int? reps;

  ChangeAddSet copyWith({
    String? entry,
    String? set,
    String? Function()? after,
    Role? role,
    Weight? Function()? weight,
    int? Function()? reps,
  }) {
    return ChangeAddSet(
      entry: entry ?? this.entry,
      set: set ?? this.set,
      after: after == null ? this.after : after(),
      role: role ?? this.role,
      weight: weight == null ? this.weight : weight(),
      reps: reps == null ? this.reps : reps(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(entry);
    serializer.serializeString(set);
    TraitHelpers.serializeOptionStr(after, serializer);
    role.serialize(serializer);
    TraitHelpers.serializeOptionWeight(weight, serializer);
    TraitHelpers.serializeOptionU32(reps, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeAddSet
      && entry == other.entry
      && set == other.set
      && after == other.after
      && role == other.role
      && weight == other.weight
      && reps == other.reps;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        set,
        after,
        role,
        weight,
        reps,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'set: $set, '
        'after: $after, '
        'role: $role, '
        'weight: $weight, '
        'reps: $reps'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeAddSet';
  }
}

@immutable
class ChangeRemoveSet extends Change {
  const ChangeRemoveSet({
    required this.set,
  }) : super();

  static ChangeRemoveSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRemoveSet(
      set: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;

  ChangeRemoveSet copyWith({
    String? set,
  }) {
    return ChangeRemoveSet(
      set: set ?? this.set,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(set);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeRemoveSet
      && set == other.set;
  }

  @override
  int get hashCode => set.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeRemoveSet';
  }
}

@immutable
class ChangeAddEntry extends Change {
  const ChangeAddEntry({
    required this.entry,
    this.after,
    required this.exercise,
  }) : super();

  static ChangeAddEntry load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeAddEntry(
      entry: deserializer.deserializeString(),
      after: TraitHelpers.deserializeOptionStr(deserializer),
      exercise: ExerciseName.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final String? after;
  final ExerciseName exercise;

  ChangeAddEntry copyWith({
    String? entry,
    String? Function()? after,
    ExerciseName? exercise,
  }) {
    return ChangeAddEntry(
      entry: entry ?? this.entry,
      after: after == null ? this.after : after(),
      exercise: exercise ?? this.exercise,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(entry);
    TraitHelpers.serializeOptionStr(after, serializer);
    exercise.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeAddEntry
      && entry == other.entry
      && after == other.after
      && exercise == other.exercise;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        after,
        exercise,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'after: $after, '
        'exercise: $exercise'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeAddEntry';
  }
}

@immutable
class ChangeRemoveEntry extends Change {
  const ChangeRemoveEntry({
    required this.entry,
  }) : super();

  static ChangeRemoveEntry load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRemoveEntry(
      entry: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;

  ChangeRemoveEntry copyWith({
    String? entry,
  }) {
    return ChangeRemoveEntry(
      entry: entry ?? this.entry,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.serializeString(entry);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeRemoveEntry
      && entry == other.entry;
  }

  @override
  int get hashCode => entry.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeRemoveEntry';
  }
}

@immutable
class ChangeMove extends Change {
  const ChangeMove({
    required this.entry,
    this.after,
  }) : super();

  static ChangeMove load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeMove(
      entry: deserializer.deserializeString(),
      after: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final String? after;

  ChangeMove copyWith({
    String? entry,
    String? Function()? after,
  }) {
    return ChangeMove(
      entry: entry ?? this.entry,
      after: after == null ? this.after : after(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeString(entry);
    TraitHelpers.serializeOptionStr(after, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeMove
      && entry == other.entry
      && after == other.after;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        after,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'after: $after'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeMove';
  }
}

@immutable
class ChangeSwap extends Change {
  const ChangeSwap({
    required this.entry,
    required this.exercise,
    required this.rest,
  }) : super();

  static ChangeSwap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeSwap(
      entry: deserializer.deserializeString(),
      exercise: ExerciseName.deserialize(deserializer),
      rest: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final ExerciseName exercise;
  final String rest;

  ChangeSwap copyWith({
    String? entry,
    ExerciseName? exercise,
    String? rest,
  }) {
    return ChangeSwap(
      entry: entry ?? this.entry,
      exercise: exercise ?? this.exercise,
      rest: rest ?? this.rest,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeString(entry);
    exercise.serialize(serializer);
    serializer.serializeString(rest);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeSwap
      && entry == other.entry
      && exercise == other.exercise
      && rest == other.rest;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        exercise,
        rest,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'exercise: $exercise, '
        'rest: $rest'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeSwap';
  }
}

@immutable
class ChangeSuperset extends Change {
  const ChangeSuperset({
    required this.entries,
    this.label,
  }) : super();

  static ChangeSuperset load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeSuperset(
      entries: TraitHelpers.deserializeVectorStr(deserializer),
      label: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<String> entries;
  final String? label;

  ChangeSuperset copyWith({
    List<String>? entries,
    String? Function()? label,
  }) {
    return ChangeSuperset(
      entries: entries ?? this.entries,
      label: label == null ? this.label : label(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    TraitHelpers.serializeVectorStr(entries, serializer);
    TraitHelpers.serializeOptionStr(label, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeSuperset
      && listEquals(entries, other.entries)
      && label == other.label;
  }

  @override
  int get hashCode => Object.hash(
        entries,
        label,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entries: $entries, '
        'label: $label'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeSuperset';
  }
}

@immutable
class ChangeSkip extends Change {
  const ChangeSkip({
    required this.entry,
    required this.skipped,
  }) : super();

  static ChangeSkip load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeSkip(
      entry: deserializer.deserializeString(),
      skipped: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final bool skipped;

  ChangeSkip copyWith({
    String? entry,
    bool? skipped,
  }) {
    return ChangeSkip(
      entry: entry ?? this.entry,
      skipped: skipped ?? this.skipped,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.serializeString(entry);
    serializer.serializeBool(skipped);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeSkip
      && entry == other.entry
      && skipped == other.skipped;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        skipped,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'skipped: $skipped'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeSkip';
  }
}

@immutable
class ChangeNoteWorkout extends Change {
  const ChangeNoteWorkout({
    required this.text,
  }) : super();

  static ChangeNoteWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeNoteWorkout(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  ChangeNoteWorkout copyWith({
    String? text,
  }) {
    return ChangeNoteWorkout(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeNoteWorkout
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

    return fullString ?? 'ChangeNoteWorkout';
  }
}

@immutable
class ChangeNoteEntry extends Change {
  const ChangeNoteEntry({
    required this.entry,
    required this.text,
  }) : super();

  static ChangeNoteEntry load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeNoteEntry(
      entry: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final String text;

  ChangeNoteEntry copyWith({
    String? entry,
    String? text,
  }) {
    return ChangeNoteEntry(
      entry: entry ?? this.entry,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.serializeString(entry);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeNoteEntry
      && entry == other.entry
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeNoteEntry';
  }
}

@immutable
class ChangeNoteSet extends Change {
  const ChangeNoteSet({
    required this.set,
    required this.text,
  }) : super();

  static ChangeNoteSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeNoteSet(
      set: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final String text;

  ChangeNoteSet copyWith({
    String? set,
    String? text,
  }) {
    return ChangeNoteSet(
      set: set ?? this.set,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.serializeString(set);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeNoteSet
      && set == other.set
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        set,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeNoteSet';
  }
}

@immutable
class ChangeStartedAt extends Change {
  const ChangeStartedAt({
    required this.at,
  }) : super();

  static ChangeStartedAt load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeStartedAt(
      at: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double at;

  ChangeStartedAt copyWith({
    double? at,
  }) {
    return ChangeStartedAt(
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.serializeFloat64(at);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeStartedAt
      && at == other.at;
  }

  @override
  int get hashCode => at.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeStartedAt';
  }
}

@immutable
class ChangeFinish extends Change {
  const ChangeFinish(
  ) : super();

  static ChangeFinish load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeFinish(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeFinish;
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

    return fullString ?? 'ChangeFinish';
  }
}

@immutable
class ChangeReopen extends Change {
  const ChangeReopen(
  ) : super();

  static ChangeReopen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeReopen(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeReopen;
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

    return fullString ?? 'ChangeReopen';
  }
}

@immutable
class ChangeDiscard extends Change {
  const ChangeDiscard(
  ) : super();

  static ChangeDiscard load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeDiscard(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeDiscard;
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

    return fullString ?? 'ChangeDiscard';
  }
}

@immutable
class ChangeRestore extends Change {
  const ChangeRestore(
  ) : super();

  static ChangeRestore load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRestore(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeRestore;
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

    return fullString ?? 'ChangeRestore';
  }
}

@immutable
class ChangeUndo extends Change {
  const ChangeUndo({
    required this.command,
  }) : super();

  static ChangeUndo load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeUndo(
      command: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String command;

  ChangeUndo copyWith({
    String? command,
  }) {
    return ChangeUndo(
      command: command ?? this.command,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    serializer.serializeString(command);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeUndo
      && command == other.command;
  }

  @override
  int get hashCode => command.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'command: $command'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeUndo';
  }
}

@immutable
class ChangeSkipSet extends Change {
  const ChangeSkipSet({
    required this.set,
    required this.skipped,
  }) : super();

  static ChangeSkipSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeSkipSet(
      set: deserializer.deserializeString(),
      skipped: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final bool skipped;

  ChangeSkipSet copyWith({
    String? set,
    bool? skipped,
  }) {
    return ChangeSkipSet(
      set: set ?? this.set,
      skipped: skipped ?? this.skipped,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    serializer.serializeString(set);
    serializer.serializeBool(skipped);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeSkipSet
      && set == other.set
      && skipped == other.skipped;
  }

  @override
  int get hashCode => Object.hash(
        set,
        skipped,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'skipped: $skipped'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeSkipSet';
  }
}

@immutable
class ChangeRest extends Change {
  const ChangeRest({
    required this.entry,
    this.seconds,
  }) : super();

  static ChangeRest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRest(
      entry: deserializer.deserializeString(),
      seconds: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String entry;
  final int? seconds;

  ChangeRest copyWith({
    String? entry,
    int? Function()? seconds,
  }) {
    return ChangeRest(
      entry: entry ?? this.entry,
      seconds: seconds == null ? this.seconds : seconds(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    serializer.serializeString(entry);
    TraitHelpers.serializeOptionU32(seconds, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeRest
      && entry == other.entry
      && seconds == other.seconds;
  }

  @override
  int get hashCode => Object.hash(
        entry,
        seconds,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'entry: $entry, '
        'seconds: $seconds'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeRest';
  }
}

@immutable
class ChangeRole extends Change {
  const ChangeRole({
    required this.set,
    required this.role,
  }) : super();

  static ChangeRole load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeRole(
      set: deserializer.deserializeString(),
      role: Role.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final Role role;

  ChangeRole copyWith({
    String? set,
    Role? role,
  }) {
    return ChangeRole(
      set: set ?? this.set,
      role: role ?? this.role,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    serializer.serializeString(set);
    role.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeRole
      && set == other.set
      && role == other.role;
  }

  @override
  int get hashCode => Object.hash(
        set,
        role,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'role: $role'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeRole';
  }
}

@immutable
class ChangeDrops extends Change {
  const ChangeDrops({
    required this.set,
    required this.done,
  }) : super();

  static ChangeDrops load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeDrops(
      set: deserializer.deserializeString(),
      done: TraitHelpers.deserializeVectorDropSet(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final List<DropSet> done;

  ChangeDrops copyWith({
    String? set,
    List<DropSet>? done,
  }) {
    return ChangeDrops(
      set: set ?? this.set,
      done: done ?? this.done,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    serializer.serializeString(set);
    TraitHelpers.serializeVectorDropSet(done, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeDrops
      && set == other.set
      && listEquals(done, other.done);
  }

  @override
  int get hashCode => Object.hash(
        set,
        done,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'done: $done'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeDrops';
  }
}

@immutable
class ChangeObserve extends Change {
  const ChangeObserve({
    required this.set,
    required this.observed,
  }) : super();

  static ChangeObserve load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChangeObserve(
      set: deserializer.deserializeString(),
      observed: Observed.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String set;
  final Observed observed;

  ChangeObserve copyWith({
    String? set,
    Observed? observed,
  }) {
    return ChangeObserve(
      set: set ?? this.set,
      observed: observed ?? this.observed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    serializer.serializeString(set);
    observed.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChangeObserve
      && set == other.set
      && observed == other.observed;
  }

  @override
  int get hashCode => Object.hash(
        set,
        observed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'observed: $observed'
        ')';
      return true;
    }());

    return fullString ?? 'ChangeObserve';
  }
}
