// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ChoiceGroup {
  const ChoiceGroup();

  void serialize(BinarySerializer serializer);

  static ChoiceGroup deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ChoiceGroupSimilar.load(deserializer);
      case 1:
        return ChoiceGroupRecent.load(deserializer);
      case 2:
        return ChoiceGroupOthers.load(deserializer);
      default:
        throw Exception('Unknown variant index for ChoiceGroup: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static ChoiceGroup bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChoiceGroup.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ChoiceGroupSimilar extends ChoiceGroup {
  const ChoiceGroupSimilar() : super();

  static ChoiceGroupSimilar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChoiceGroupSimilar();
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

    return other is ChoiceGroupSimilar;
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

    return fullString ?? 'ChoiceGroupSimilar';
  }
}

@immutable
class ChoiceGroupRecent extends ChoiceGroup {
  const ChoiceGroupRecent() : super();

  static ChoiceGroupRecent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChoiceGroupRecent();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChoiceGroupRecent;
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

    return fullString ?? 'ChoiceGroupRecent';
  }
}

@immutable
class ChoiceGroupOthers extends ChoiceGroup {
  const ChoiceGroupOthers() : super();

  static ChoiceGroupOthers load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChoiceGroupOthers();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ChoiceGroupOthers;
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

    return fullString ?? 'ChoiceGroupOthers';
  }
}
