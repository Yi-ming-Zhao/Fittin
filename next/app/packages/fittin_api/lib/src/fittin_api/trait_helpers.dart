// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';
class TraitHelpers {
  static void serializeOptionDoneSet(DoneSet? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static DoneSet? deserializeOptionDoneSet(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return DoneSet.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionExerciseName(ExerciseName? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ExerciseName? deserializeOptionExerciseName(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ExerciseName.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPlannedSet(PlannedSet? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static PlannedSet? deserializeOptionPlannedSet(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return PlannedSet.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPlates(Plates? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Plates? deserializeOptionPlates(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Plates.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionRunView(RunView? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static RunView? deserializeOptionRunView(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return RunView.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionWeight(Weight? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Weight? deserializeOptionWeight(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Weight.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionF64(double? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        serializer.serializeFloat64(value);
    }
  }

  static double? deserializeOptionF64(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return deserializer.deserializeFloat64();
    } else {
        return null;
    }
  }

  static void serializeOptionStr(String? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        serializer.serializeString(value);
    }
  }

  static String? deserializeOptionStr(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return deserializer.deserializeString();
    } else {
        return null;
    }
  }

  static void serializeOptionU32(int? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        serializer.serializeUint32(value);
    }
  }

  static int? deserializeOptionU32(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return deserializer.deserializeUint32();
    } else {
        return null;
    }
  }

  static void serializeVectorBackupCard(List<BackupCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<BackupCard> deserializeVectorBackupCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => BackupCard.deserialize(deserializer));
  }

  static void serializeVectorCardLine(List<CardLine> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardLine> deserializeVectorCardLine(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardLine.deserialize(deserializer));
  }

  static void serializeVectorChange(List<Change> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Change> deserializeVectorChange(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Change.deserialize(deserializer));
  }

  static void serializeVectorDayCard(List<DayCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DayCard> deserializeVectorDayCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DayCard.deserialize(deserializer));
  }

  static void serializeVectorDifference(List<Difference> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Difference> deserializeVectorDifference(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Difference.deserialize(deserializer));
  }

  static void serializeVectorDoneSet(List<DoneSet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DoneSet> deserializeVectorDoneSet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DoneSet.deserialize(deserializer));
  }

  static void serializeVectorEffect(List<Effect> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Effect> deserializeVectorEffect(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Effect.deserialize(deserializer));
  }

  static void serializeVectorEntryView(List<EntryView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<EntryView> deserializeVectorEntryView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => EntryView.deserialize(deserializer));
  }

  static void serializeVectorExerciseName(List<ExerciseName> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ExerciseName> deserializeVectorExerciseName(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ExerciseName.deserialize(deserializer));
  }

  static void serializeVectorIgnoredChange(List<IgnoredChange> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<IgnoredChange> deserializeVectorIgnoredChange(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => IgnoredChange.deserialize(deserializer));
  }

  static void serializeVectorLiftMax(List<LiftMax> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<LiftMax> deserializeVectorLiftMax(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => LiftMax.deserialize(deserializer));
  }

  static void serializeVectorMaxView(List<MaxView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MaxView> deserializeVectorMaxView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MaxView.deserialize(deserializer));
  }

  static void serializeVectorPlanName(List<PlanName> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlanName> deserializeVectorPlanName(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlanName.deserialize(deserializer));
  }

  static void serializeVectorPlannedSet(List<PlannedSet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlannedSet> deserializeVectorPlannedSet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlannedSet.deserialize(deserializer));
  }

  static void serializeVectorPlannedSlot(List<PlannedSlot> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlannedSlot> deserializeVectorPlannedSlot(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlannedSlot.deserialize(deserializer));
  }

  static void serializeVectorPlateCount(List<PlateCount> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlateCount> deserializeVectorPlateCount(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlateCount.deserialize(deserializer));
  }

  static void serializeVectorProgramCard(List<ProgramCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ProgramCard> deserializeVectorProgramCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ProgramCard.deserialize(deserializer));
  }

  static void serializeVectorProposalView(List<ProposalView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ProposalView> deserializeVectorProposalView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ProposalView.deserialize(deserializer));
  }

  static void serializeVectorSetView(List<SetView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<SetView> deserializeVectorSetView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => SetView.deserialize(deserializer));
  }

  static void serializeVectorWorkoutCard(List<WorkoutCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<WorkoutCard> deserializeVectorWorkoutCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => WorkoutCard.deserialize(deserializer));
  }

  static void serializeVectorStr(List<String> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        serializer.serializeString(item);
    }
  }

  static List<String> deserializeVectorStr(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => deserializer.deserializeString());
  }

  static void serializeVectorU32(List<int> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        serializer.serializeUint32(item);
    }
  }

  static List<int> deserializeVectorU32(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => deserializer.deserializeUint32());
  }

}

