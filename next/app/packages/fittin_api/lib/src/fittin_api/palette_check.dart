// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PaletteCheck {
  const PaletteCheck({
    required this.rule,
    required this.found,
    required this.needed,
    required this.passes,
    this.fix,
  });

  static PaletteCheck deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PaletteCheck(
      rule: PaletteRule.deserialize(deserializer),
      found: deserializer.deserializeFloat64(),
      needed: deserializer.deserializeFloat64(),
      passes: deserializer.deserializeBool(),
      fix: TraitHelpers.deserializeOptionPaletteColor(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PaletteCheck bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PaletteCheck.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final PaletteRule rule;
  final double found;
  final double needed;
  final bool passes;
  final PaletteColor? fix;

  PaletteCheck copyWith({
    PaletteRule? rule,
    double? found,
    double? needed,
    bool? passes,
    PaletteColor? Function()? fix,
  }) {
    return PaletteCheck(
      rule: rule ?? this.rule,
      found: found ?? this.found,
      needed: needed ?? this.needed,
      passes: passes ?? this.passes,
      fix: fix == null ? this.fix : fix(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    rule.serialize(serializer);
    serializer.serializeFloat64(found);
    serializer.serializeFloat64(needed);
    serializer.serializeBool(passes);
    TraitHelpers.serializeOptionPaletteColor(fix, serializer);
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

    return other is PaletteCheck &&
        rule == other.rule &&
        found == other.found &&
        needed == other.needed &&
        passes == other.passes &&
        fix == other.fix;
  }

  @override
  int get hashCode => Object.hash(
        rule,
        found,
        needed,
        passes,
        fix,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'rule: $rule, '
          'found: $found, '
          'needed: $needed, '
          'passes: $passes, '
          'fix: $fix'
          ')';
      return true;
    }());

    return fullString ?? 'PaletteCheck';
  }
}
