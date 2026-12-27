// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ToolLine {
  const ToolLine({
    required this.id,
    required this.tool,
    required this.subject,
    this.count,
    required this.failed,
  });

  static ToolLine deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ToolLine(
      id: deserializer.deserializeString(),
      tool: AgentTool.deserialize(deserializer),
      subject: deserializer.deserializeString(),
      count: TraitHelpers.deserializeOptionU32(deserializer),
      failed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ToolLine bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ToolLine.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final AgentTool tool;
  final String subject;
  final int? count;
  final bool failed;

  ToolLine copyWith({
    String? id,
    AgentTool? tool,
    String? subject,
    int? Function()? count,
    bool? failed,
  }) {
    return ToolLine(
      id: id ?? this.id,
      tool: tool ?? this.tool,
      subject: subject ?? this.subject,
      count: count == null ? this.count : count(),
      failed: failed ?? this.failed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    tool.serialize(serializer);
    serializer.serializeString(subject);
    TraitHelpers.serializeOptionU32(count, serializer);
    serializer.serializeBool(failed);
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

    return other is ToolLine
      && id == other.id
      && tool == other.tool
      && subject == other.subject
      && count == other.count
      && failed == other.failed;
  }

  @override
  int get hashCode => Object.hash(
        id,
        tool,
        subject,
        count,
        failed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'tool: $tool, '
        'subject: $subject, '
        'count: $count, '
        'failed: $failed'
        ')';
      return true;
    }());

    return fullString ?? 'ToolLine';
  }
}
