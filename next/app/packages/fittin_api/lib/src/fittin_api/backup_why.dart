// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class BackupWhy {
  const BackupWhy();

  void serialize(BinarySerializer serializer);

  static BackupWhy deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return BackupWhyDaily.load(deserializer);
      case 1:
        return BackupWhyAsked.load(deserializer);
      case 2:
        return BackupWhyBeforeUpdate.load(deserializer);
      case 3:
        return BackupWhyBeforeRestore.load(deserializer);
      default:
        throw Exception('Unknown variant index for BackupWhy: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static BackupWhy bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BackupWhy.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class BackupWhyDaily extends BackupWhy {
  const BackupWhyDaily() : super();

  static BackupWhyDaily load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BackupWhyDaily();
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

    return other is BackupWhyDaily;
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

    return fullString ?? 'BackupWhyDaily';
  }
}

@immutable
class BackupWhyAsked extends BackupWhy {
  const BackupWhyAsked() : super();

  static BackupWhyAsked load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BackupWhyAsked();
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

    return other is BackupWhyAsked;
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

    return fullString ?? 'BackupWhyAsked';
  }
}

@immutable
class BackupWhyBeforeUpdate extends BackupWhy {
  const BackupWhyBeforeUpdate() : super();

  static BackupWhyBeforeUpdate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BackupWhyBeforeUpdate();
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

    return other is BackupWhyBeforeUpdate;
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

    return fullString ?? 'BackupWhyBeforeUpdate';
  }
}

@immutable
class BackupWhyBeforeRestore extends BackupWhy {
  const BackupWhyBeforeRestore() : super();

  static BackupWhyBeforeRestore load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BackupWhyBeforeRestore();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is BackupWhyBeforeRestore;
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

    return fullString ?? 'BackupWhyBeforeRestore';
  }
}
