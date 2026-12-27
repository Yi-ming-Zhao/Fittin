// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ImportView {
  const ImportView({
    required this.file,
    required this.name,
    required this.format,
    this.table,
    required this.activities,
    required this.notes,
  });

  static ImportView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportView(
      file: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      format: ImportFormat.deserialize(deserializer),
      table: TraitHelpers.deserializeOptionImportTable(deserializer),
      activities: TraitHelpers.deserializeVectorImportCard(deserializer),
      notes: TraitHelpers.deserializeVectorImportNote(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ImportView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String file;
  final String name;
  final ImportFormat format;
  final ImportTable? table;
  final List<ImportCard> activities;
  final List<ImportNote> notes;

  ImportView copyWith({
    String? file,
    String? name,
    ImportFormat? format,
    ImportTable? Function()? table,
    List<ImportCard>? activities,
    List<ImportNote>? notes,
  }) {
    return ImportView(
      file: file ?? this.file,
      name: name ?? this.name,
      format: format ?? this.format,
      table: table == null ? this.table : table(),
      activities: activities ?? this.activities,
      notes: notes ?? this.notes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(file);
    serializer.serializeString(name);
    format.serialize(serializer);
    TraitHelpers.serializeOptionImportTable(table, serializer);
    TraitHelpers.serializeVectorImportCard(activities, serializer);
    TraitHelpers.serializeVectorImportNote(notes, serializer);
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

    return other is ImportView
      && file == other.file
      && name == other.name
      && format == other.format
      && table == other.table
      && listEquals(activities, other.activities)
      && listEquals(notes, other.notes);
  }

  @override
  int get hashCode => Object.hash(
        file,
        name,
        format,
        table,
        activities,
        notes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'file: $file, '
        'name: $name, '
        'format: $format, '
        'table: $table, '
        'activities: $activities, '
        'notes: $notes'
        ')';
      return true;
    }());

    return fullString ?? 'ImportView';
  }
}
