// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';
class TraitHelpers {
  static void serializeOptionBestSet(BestSet? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static BestSet? deserializeOptionBestSet(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return BestSet.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionCardioForm(CardioForm? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static CardioForm? deserializeOptionCardioForm(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return CardioForm.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionCardioRecordView(CardioRecordView? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static CardioRecordView? deserializeOptionCardioRecordView(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return CardioRecordView.deserialize(deserializer);
    } else {
        return null;
    }
  }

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

  static void serializeOptionEquipmentKind(EquipmentKind? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static EquipmentKind? deserializeOptionEquipmentKind(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return EquipmentKind.deserialize(deserializer);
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

  static void serializeOptionImportTable(ImportTable? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ImportTable? deserializeOptionImportTable(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ImportTable.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionLength(Length? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Length? deserializeOptionLength(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Length.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionMuscle(Muscle? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Muscle? deserializeOptionMuscle(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Muscle.deserialize(deserializer);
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

  static void serializeOptionVariation(Variation? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Variation? deserializeOptionVariation(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Variation.deserialize(deserializer);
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

  static void serializeVectorAction(List<Action> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Action> deserializeVectorAction(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Action.deserialize(deserializer));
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

  static void serializeVectorBlockView(List<BlockView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<BlockView> deserializeVectorBlockView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => BlockView.deserialize(deserializer));
  }

  static void serializeVectorBodyPoint(List<BodyPoint> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<BodyPoint> deserializeVectorBodyPoint(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => BodyPoint.deserialize(deserializer));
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

  static void serializeVectorCardioActivityProblem(List<CardioActivityProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardioActivityProblem> deserializeVectorCardioActivityProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardioActivityProblem.deserialize(deserializer));
  }

  static void serializeVectorCardioActivityView(List<CardioActivityView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardioActivityView> deserializeVectorCardioActivityView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardioActivityView.deserialize(deserializer));
  }

  static void serializeVectorCardioCard(List<CardioCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardioCard> deserializeVectorCardioCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardioCard.deserialize(deserializer));
  }

  static void serializeVectorCardioMetric(List<CardioMetric> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardioMetric> deserializeVectorCardioMetric(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardioMetric.deserialize(deserializer));
  }

  static void serializeVectorCardioProblem(List<CardioProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardioProblem> deserializeVectorCardioProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardioProblem.deserialize(deserializer));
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

  static void serializeVectorCondition(List<Condition> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Condition> deserializeVectorCondition(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Condition.deserialize(deserializer));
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

  static void serializeVectorDayView(List<DayView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DayView> deserializeVectorDayView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DayView.deserialize(deserializer));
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

  static void serializeVectorExerciseCard(List<ExerciseCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ExerciseCard> deserializeVectorExerciseCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ExerciseCard.deserialize(deserializer));
  }

  static void serializeVectorExerciseProblem(List<ExerciseProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ExerciseProblem> deserializeVectorExerciseProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ExerciseProblem.deserialize(deserializer));
  }

  static void serializeVectorGroupView(List<GroupView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<GroupView> deserializeVectorGroupView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => GroupView.deserialize(deserializer));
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

  static void serializeVectorImportCard(List<ImportCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ImportCard> deserializeVectorImportCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ImportCard.deserialize(deserializer));
  }

  static void serializeVectorImportColumn(List<ImportColumn> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ImportColumn> deserializeVectorImportColumn(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ImportColumn.deserialize(deserializer));
  }

  static void serializeVectorImportNote(List<ImportNote> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ImportNote> deserializeVectorImportNote(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ImportNote.deserialize(deserializer));
  }

  static void serializeVectorLapView(List<LapView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<LapView> deserializeVectorLapView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => LapView.deserialize(deserializer));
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

  static void serializeVectorLiftTrend(List<LiftTrend> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<LiftTrend> deserializeVectorLiftTrend(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => LiftTrend.deserialize(deserializer));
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

  static void serializeVectorMeasurementProblem(List<MeasurementProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MeasurementProblem> deserializeVectorMeasurementProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MeasurementProblem.deserialize(deserializer));
  }

  static void serializeVectorMeasurementView(List<MeasurementView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MeasurementView> deserializeVectorMeasurementView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MeasurementView.deserialize(deserializer));
  }

  static void serializeVectorMetricField(List<MetricField> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MetricField> deserializeVectorMetricField(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MetricField.deserialize(deserializer));
  }

  static void serializeVectorMetricValue(List<MetricValue> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MetricValue> deserializeVectorMetricValue(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MetricValue.deserialize(deserializer));
  }

  static void serializeVectorMonthView(List<MonthView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MonthView> deserializeVectorMonthView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MonthView.deserialize(deserializer));
  }

  static void serializeVectorMuscle(List<Muscle> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Muscle> deserializeVectorMuscle(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Muscle.deserialize(deserializer));
  }

  static void serializeVectorPhotoCard(List<PhotoCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PhotoCard> deserializeVectorPhotoCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PhotoCard.deserialize(deserializer));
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

  static void serializeVectorPlannedDay(List<PlannedDay> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlannedDay> deserializeVectorPlannedDay(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlannedDay.deserialize(deserializer));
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

  static void serializeVectorRecordingCard(List<RecordingCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RecordingCard> deserializeVectorRecordingCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RecordingCard.deserialize(deserializer));
  }

  static void serializeVectorRecordingEvent(List<RecordingEvent> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RecordingEvent> deserializeVectorRecordingEvent(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RecordingEvent.deserialize(deserializer));
  }

  static void serializeVectorRouteCard(List<RouteCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RouteCard> deserializeVectorRouteCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RouteCard.deserialize(deserializer));
  }

  static void serializeVectorRouteMark(List<RouteMark> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RouteMark> deserializeVectorRouteMark(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RouteMark.deserialize(deserializer));
  }

  static void serializeVectorRoutePlace(List<RoutePlace> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RoutePlace> deserializeVectorRoutePlace(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RoutePlace.deserialize(deserializer));
  }

  static void serializeVectorRuleView(List<RuleView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RuleView> deserializeVectorRuleView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RuleView.deserialize(deserializer));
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

  static void serializeVectorSlotView(List<SlotView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<SlotView> deserializeVectorSlotView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => SlotView.deserialize(deserializer));
  }

  static void serializeVectorStageView(List<StageView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<StageView> deserializeVectorStageView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => StageView.deserialize(deserializer));
  }

  static void serializeVectorTechnique(List<Technique> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Technique> deserializeVectorTechnique(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Technique.deserialize(deserializer));
  }

  static void serializeVectorTrackView(List<TrackView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TrackView> deserializeVectorTrackView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TrackView.deserialize(deserializer));
  }

  static void serializeVectorWeekView(List<WeekView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<WeekView> deserializeVectorWeekView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => WeekView.deserialize(deserializer));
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

  static void serializeVectorF64(List<double> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        serializer.serializeFloat64(item);
    }
  }

  static List<double> deserializeVectorF64(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => deserializer.deserializeFloat64());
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

  static void serializeVectorVectorRoutePlace(List<List<RoutePlace>> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        TraitHelpers.serializeVectorRoutePlace(item, serializer);
    }
  }

  static List<List<RoutePlace>> deserializeVectorVectorRoutePlace(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TraitHelpers.deserializeVectorRoutePlace(deserializer));
  }

  static void serializeVectorVectorStr(List<List<String>> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        TraitHelpers.serializeVectorStr(item, serializer);
    }
  }

  static List<List<String>> deserializeVectorVectorStr(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TraitHelpers.deserializeVectorStr(deserializer));
  }

}

