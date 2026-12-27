// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TextProblem {
  const TextProblem({
    required this.line,
    required this.column,
    required this.fault,
  });

  static TextProblem deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextProblem(
      line: deserializer.deserializeUint32(),
      column: deserializer.deserializeUint32(),
      fault: TextFault.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TextProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TextProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int line;
  final int column;
  final TextFault fault;

  TextProblem copyWith({
    int? line,
    int? column,
    TextFault? fault,
  }) {
    return TextProblem(
      line: line ?? this.line,
      column: column ?? this.column,
      fault: fault ?? this.fault,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(line);
    serializer.serializeUint32(column);
    fault.serialize(serializer);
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

    return other is TextProblem &&
        line == other.line &&
        column == other.column &&
        fault == other.fault;
  }

  @override
  int get hashCode => Object.hash(
        line,
        column,
        fault,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'line: $line, '
          'column: $column, '
          'fault: $fault'
          ')';
      return true;
    }());

    return fullString ?? 'TextProblem';
  }
}
