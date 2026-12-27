// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WorkoutView {
  const WorkoutView({
    required this.id,
    required this.status,
    required this.startedAt,
    this.finishedAt,
    this.discardedAt,
    required this.title,
    required this.entries,
    required this.note,
    this.undo,
    required this.ignored,
    required this.effects,
    required this.totals,
    required this.records,
    this.rest,
    this.program,
  });

  static WorkoutView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WorkoutView(
      id: deserializer.deserializeString(),
      status: Status.deserialize(deserializer),
      startedAt: deserializer.deserializeFloat64(),
      finishedAt: TraitHelpers.deserializeOptionF64(deserializer),
      discardedAt: TraitHelpers.deserializeOptionF64(deserializer),
      title: deserializer.deserializeString(),
      entries: TraitHelpers.deserializeVectorEntryView(deserializer),
      note: deserializer.deserializeString(),
      undo: TraitHelpers.deserializeOptionStr(deserializer),
      ignored: TraitHelpers.deserializeVectorIgnoredChange(deserializer),
      effects: TraitHelpers.deserializeVectorEffect(deserializer),
      totals: Totals.deserialize(deserializer),
      records: TraitHelpers.deserializeVectorNewRecord(deserializer),
      rest: TraitHelpers.deserializeOptionRestView(deserializer),
      program: TraitHelpers.deserializeOptionProgramVersion(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WorkoutView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WorkoutView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final Status status;
  final double startedAt;
  final double? finishedAt;
  final double? discardedAt;
  final String title;
  final List<EntryView> entries;
  final String note;
  final String? undo;
  final List<IgnoredChange> ignored;
  final List<Effect> effects;
  final Totals totals;
  final List<NewRecord> records;
  final RestView? rest;
  final ProgramVersion? program;

  WorkoutView copyWith({
    String? id,
    Status? status,
    double? startedAt,
    double? Function()? finishedAt,
    double? Function()? discardedAt,
    String? title,
    List<EntryView>? entries,
    String? note,
    String? Function()? undo,
    List<IgnoredChange>? ignored,
    List<Effect>? effects,
    Totals? totals,
    List<NewRecord>? records,
    RestView? Function()? rest,
    ProgramVersion? Function()? program,
  }) {
    return WorkoutView(
      id: id ?? this.id,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt == null ? this.finishedAt : finishedAt(),
      discardedAt: discardedAt == null ? this.discardedAt : discardedAt(),
      title: title ?? this.title,
      entries: entries ?? this.entries,
      note: note ?? this.note,
      undo: undo == null ? this.undo : undo(),
      ignored: ignored ?? this.ignored,
      effects: effects ?? this.effects,
      totals: totals ?? this.totals,
      records: records ?? this.records,
      rest: rest == null ? this.rest : rest(),
      program: program == null ? this.program : program(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    status.serialize(serializer);
    serializer.serializeFloat64(startedAt);
    TraitHelpers.serializeOptionF64(finishedAt, serializer);
    TraitHelpers.serializeOptionF64(discardedAt, serializer);
    serializer.serializeString(title);
    TraitHelpers.serializeVectorEntryView(entries, serializer);
    serializer.serializeString(note);
    TraitHelpers.serializeOptionStr(undo, serializer);
    TraitHelpers.serializeVectorIgnoredChange(ignored, serializer);
    TraitHelpers.serializeVectorEffect(effects, serializer);
    totals.serialize(serializer);
    TraitHelpers.serializeVectorNewRecord(records, serializer);
    TraitHelpers.serializeOptionRestView(rest, serializer);
    TraitHelpers.serializeOptionProgramVersion(program, serializer);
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

    return other is WorkoutView
      && id == other.id
      && status == other.status
      && startedAt == other.startedAt
      && finishedAt == other.finishedAt
      && discardedAt == other.discardedAt
      && title == other.title
      && listEquals(entries, other.entries)
      && note == other.note
      && undo == other.undo
      && listEquals(ignored, other.ignored)
      && listEquals(effects, other.effects)
      && totals == other.totals
      && listEquals(records, other.records)
      && rest == other.rest
      && program == other.program;
  }

  @override
  int get hashCode => Object.hash(
        id,
        status,
        startedAt,
        finishedAt,
        discardedAt,
        title,
        entries,
        note,
        undo,
        ignored,
        effects,
        totals,
        records,
        rest,
        program,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'status: $status, '
        'startedAt: $startedAt, '
        'finishedAt: $finishedAt, '
        'discardedAt: $discardedAt, '
        'title: $title, '
        'entries: $entries, '
        'note: $note, '
        'undo: $undo, '
        'ignored: $ignored, '
        'effects: $effects, '
        'totals: $totals, '
        'records: $records, '
        'rest: $rest, '
        'program: $program'
        ')';
      return true;
    }());

    return fullString ?? 'WorkoutView';
  }
}
