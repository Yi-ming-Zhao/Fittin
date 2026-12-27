// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AgentTool {
  const AgentTool();

  void serialize(BinarySerializer serializer);

  static AgentTool deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AgentToolTraining.load(deserializer);
      case 1: return AgentToolPrograms.load(deserializer);
      case 2: return AgentToolProgram.load(deserializer);
      case 3: return AgentToolHistory.load(deserializer);
      case 4: return AgentToolWorkout.load(deserializer);
      case 5: return AgentToolProgress.load(deserializer);
      case 6: return AgentToolExercises.load(deserializer);
      case 7: return AgentToolSettings.load(deserializer);
      case 8: return AgentToolChart.load(deserializer);
      case 9: return AgentToolProposal.load(deserializer);
      case 10: return AgentToolUnknown.load(deserializer);
      case 11: return AgentToolVolume.load(deserializer);
      case 12: return AgentToolBody.load(deserializer);
      default: throw Exception('Unknown variant index for AgentTool: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AgentTool bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentTool.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AgentToolTraining extends AgentTool {
  const AgentToolTraining(
  ) : super();

  static AgentToolTraining load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolTraining(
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

    return other is AgentToolTraining;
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

    return fullString ?? 'AgentToolTraining';
  }
}

@immutable
class AgentToolPrograms extends AgentTool {
  const AgentToolPrograms(
  ) : super();

  static AgentToolPrograms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolPrograms(
    );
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

    return other is AgentToolPrograms;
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

    return fullString ?? 'AgentToolPrograms';
  }
}

@immutable
class AgentToolProgram extends AgentTool {
  const AgentToolProgram(
  ) : super();

  static AgentToolProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolProgram(
    );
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

    return other is AgentToolProgram;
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

    return fullString ?? 'AgentToolProgram';
  }
}

@immutable
class AgentToolHistory extends AgentTool {
  const AgentToolHistory(
  ) : super();

  static AgentToolHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolHistory(
    );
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

    return other is AgentToolHistory;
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

    return fullString ?? 'AgentToolHistory';
  }
}

@immutable
class AgentToolWorkout extends AgentTool {
  const AgentToolWorkout(
  ) : super();

  static AgentToolWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolWorkout(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolWorkout;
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

    return fullString ?? 'AgentToolWorkout';
  }
}

@immutable
class AgentToolProgress extends AgentTool {
  const AgentToolProgress(
  ) : super();

  static AgentToolProgress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolProgress(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolProgress;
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

    return fullString ?? 'AgentToolProgress';
  }
}

@immutable
class AgentToolExercises extends AgentTool {
  const AgentToolExercises(
  ) : super();

  static AgentToolExercises load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolExercises(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolExercises;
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

    return fullString ?? 'AgentToolExercises';
  }
}

@immutable
class AgentToolSettings extends AgentTool {
  const AgentToolSettings(
  ) : super();

  static AgentToolSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolSettings(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolSettings;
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

    return fullString ?? 'AgentToolSettings';
  }
}

@immutable
class AgentToolChart extends AgentTool {
  const AgentToolChart(
  ) : super();

  static AgentToolChart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolChart(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolChart;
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

    return fullString ?? 'AgentToolChart';
  }
}

@immutable
class AgentToolProposal extends AgentTool {
  const AgentToolProposal(
  ) : super();

  static AgentToolProposal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolProposal(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolProposal;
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

    return fullString ?? 'AgentToolProposal';
  }
}

@immutable
class AgentToolUnknown extends AgentTool {
  const AgentToolUnknown(
  ) : super();

  static AgentToolUnknown load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolUnknown(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolUnknown;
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

    return fullString ?? 'AgentToolUnknown';
  }
}

@immutable
class AgentToolVolume extends AgentTool {
  const AgentToolVolume(
  ) : super();

  static AgentToolVolume load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolVolume(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolVolume;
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

    return fullString ?? 'AgentToolVolume';
  }
}

@immutable
class AgentToolBody extends AgentTool {
  const AgentToolBody(
  ) : super();

  static AgentToolBody load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentToolBody(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentToolBody;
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

    return fullString ?? 'AgentToolBody';
  }
}
