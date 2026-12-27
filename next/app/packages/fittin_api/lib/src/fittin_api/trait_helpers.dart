// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';
class TraitHelpers {
  static void serializeMapStrToStr(Map<String, String> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    final offsets = List<int>.filled(value.length, 0);
    var count = 0;
    value.entries.forEach((entry) {
      offsets[count++] = serializer.offset;
      serializer.serializeString(entry.key);
      serializer.serializeString(entry.value);
    });
  }

  static Map<String, String> deserializeMapStrToStr(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    final obj = <String, String>{};
    var previousKeyStart = 0;
    var previousKeyEnd = 0;
    for (var i = 0; i < length; i++) {
        final keyStart = deserializer.offset;
        String key = deserializer.deserializeString();
        final keyEnd = deserializer.offset;
        if (i > 0) {
            deserializer.checkThatKeySlicesAreIncreasing(
                Slice(previousKeyStart, previousKeyEnd),
                Slice(keyStart, keyEnd),
            );
        }
        previousKeyStart = keyStart;
        previousKeyEnd = keyEnd;
        String value = deserializer.deserializeString();
        obj.putIfAbsent(key, () => value);
    }
    return obj;
  }

  static void serializeOptionAccountOwner(AccountOwner? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static AccountOwner? deserializeOptionAccountOwner(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return AccountOwner.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionAgentCall(AgentCall? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static AgentCall? deserializeOptionAgentCall(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return AgentCall.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionAgentSetup(AgentSetup? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static AgentSetup? deserializeOptionAgentSetup(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return AgentSetup.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionAgentTestResult(AgentTestResult? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static AgentTestResult? deserializeOptionAgentTestResult(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return AgentTestResult.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionAgentTested(AgentTested? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static AgentTested? deserializeOptionAgentTested(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return AgentTested.deserialize(deserializer);
    } else {
        return null;
    }
  }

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

  static void serializeOptionBodyPart(BodyPart? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static BodyPart? deserializeOptionBodyPart(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return BodyPart.deserialize(deserializer);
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

  static void serializeOptionChangeValue(ChangeValue? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ChangeValue? deserializeOptionChangeValue(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ChangeValue.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionClipPlace(ClipPlace? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ClipPlace? deserializeOptionClipPlace(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ClipPlace.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionCurrentEstimate(CurrentEstimate? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static CurrentEstimate? deserializeOptionCurrentEstimate(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return CurrentEstimate.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionDate(Date? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Date? deserializeOptionDate(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Date.deserialize(deserializer);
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

  static void serializeOptionImproved(Improved? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Improved? deserializeOptionImproved(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Improved.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionLastUse(LastUse? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static LastUse? deserializeOptionLastUse(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return LastUse.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionLeftOut(LeftOut? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static LeftOut? deserializeOptionLeftOut(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return LeftOut.deserialize(deserializer);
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

  static void serializeOptionLoad(Load? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Load? deserializeOptionLoad(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Load.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionLoggingMode(LoggingMode? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static LoggingMode? deserializeOptionLoggingMode(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return LoggingMode.deserialize(deserializer);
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

  static void serializeOptionOutcome(Outcome? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Outcome? deserializeOptionOutcome(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Outcome.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPaletteColor(PaletteColor? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static PaletteColor? deserializeOptionPaletteColor(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return PaletteColor.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPatternForm(PatternForm? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static PatternForm? deserializeOptionPatternForm(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return PatternForm.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPlanName(PlanName? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static PlanName? deserializeOptionPlanName(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return PlanName.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPlanWeek(PlanWeek? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static PlanWeek? deserializeOptionPlanWeek(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return PlanWeek.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionPlannedAim(PlannedAim? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static PlannedAim? deserializeOptionPlannedAim(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return PlannedAim.deserialize(deserializer);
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

  static void serializeOptionProgramCopy(ProgramCopy? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ProgramCopy? deserializeOptionProgramCopy(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ProgramCopy.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionProgramForm(ProgramForm? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ProgramForm? deserializeOptionProgramForm(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ProgramForm.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionRated(Rated? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Rated? deserializeOptionRated(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Rated.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionRatedForm(RatedForm? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static RatedForm? deserializeOptionRatedForm(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return RatedForm.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionReading(Reading? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Reading? deserializeOptionReading(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Reading.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionReps(Reps? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Reps? deserializeOptionReps(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Reps.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionRestView(RestView? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static RestView? deserializeOptionRestView(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return RestView.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionReviewedOnly(ReviewedOnly? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static ReviewedOnly? deserializeOptionReviewedOnly(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return ReviewedOnly.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionRouteToSend(RouteToSend? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static RouteToSend? deserializeOptionRouteToSend(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return RouteToSend.deserialize(deserializer);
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

  static void serializeOptionSetClip(SetClip? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static SetClip? deserializeOptionSetClip(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return SetClip.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionSetRef(SetRef? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static SetRef? deserializeOptionSetRef(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return SetRef.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionStall(Stall? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Stall? deserializeOptionStall(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Stall.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionStepBackForm(StepBackForm? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static StepBackForm? deserializeOptionStepBackForm(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return StepBackForm.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionStoppedRun(StoppedRun? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static StoppedRun? deserializeOptionStoppedRun(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return StoppedRun.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionStrengthPoint(StrengthPoint? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static StrengthPoint? deserializeOptionStrengthPoint(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return StrengthPoint.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionTopMuscle(TopMuscle? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static TopMuscle? deserializeOptionTopMuscle(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return TopMuscle.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionTotal(Total? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static Total? deserializeOptionTotal(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return Total.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionTrackForm(TrackForm? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static TrackForm? deserializeOptionTrackForm(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return TrackForm.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionUnusualWeight(UnusualWeight? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static UnusualWeight? deserializeOptionUnusualWeight(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return UnusualWeight.deserialize(deserializer);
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

  static void serializeOptionWeightUnit(WeightUnit? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static WeightUnit? deserializeOptionWeightUnit(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return WeightUnit.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionWorkoutProgram(WorkoutProgram? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        value.serialize(serializer);
    }
  }

  static WorkoutProgram? deserializeOptionWorkoutProgram(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return WorkoutProgram.deserialize(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionBool(bool? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        serializer.serializeBool(value);
    }
  }

  static bool? deserializeOptionBool(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return deserializer.deserializeBool();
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

  static void serializeOptionVectorPlateChange(List<PlateChange>? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        TraitHelpers.serializeVectorPlateChange(value, serializer);
    }
  }

  static List<PlateChange>? deserializeOptionVectorPlateChange(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return TraitHelpers.deserializeVectorPlateChange(deserializer);
    } else {
        return null;
    }
  }

  static void serializeOptionVectorStr(List<String>? value, BinarySerializer serializer) {
    if (value == null) {
        serializer.serializeOptionTag(false);
    } else {
        serializer.serializeOptionTag(true);
        TraitHelpers.serializeVectorStr(value, serializer);
    }
  }

  static List<String>? deserializeOptionVectorStr(BinaryDeserializer deserializer) {
    final tag = deserializer.deserializeOptionTag();
    if (tag) {
        return TraitHelpers.deserializeVectorStr(deserializer);
    } else {
        return null;
    }
  }

  static void serializeVectorAccountDevice(List<AccountDevice> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<AccountDevice> deserializeVectorAccountDevice(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => AccountDevice.deserialize(deserializer));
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

  static void serializeVectorActionForm(List<ActionForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ActionForm> deserializeVectorActionForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ActionForm.deserialize(deserializer));
  }

  static void serializeVectorAgentPreference(List<AgentPreference> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<AgentPreference> deserializeVectorAgentPreference(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => AgentPreference.deserialize(deserializer));
  }

  static void serializeVectorAgentProposal(List<AgentProposal> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<AgentProposal> deserializeVectorAgentProposal(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => AgentProposal.deserialize(deserializer));
  }

  static void serializeVectorAgentSetupProblem(List<AgentSetupProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<AgentSetupProblem> deserializeVectorAgentSetupProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => AgentSetupProblem.deserialize(deserializer));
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

  static void serializeVectorBarForm(List<BarForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<BarForm> deserializeVectorBarForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => BarForm.deserialize(deserializer));
  }

  static void serializeVectorBlockForm(List<BlockForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<BlockForm> deserializeVectorBlockForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => BlockForm.deserialize(deserializer));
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

  static void serializeVectorCardioWeekView(List<CardioWeekView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CardioWeekView> deserializeVectorCardioWeekView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CardioWeekView.deserialize(deserializer));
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

  static void serializeVectorChangeRow(List<ChangeRow> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ChangeRow> deserializeVectorChangeRow(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ChangeRow.deserialize(deserializer));
  }

  static void serializeVectorChartPoint(List<ChartPoint> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ChartPoint> deserializeVectorChartPoint(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ChartPoint.deserialize(deserializer));
  }

  static void serializeVectorChatCard(List<ChatCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ChatCard> deserializeVectorChatCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ChatCard.deserialize(deserializer));
  }

  static void serializeVectorChatItem(List<ChatItem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ChatItem> deserializeVectorChatItem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ChatItem.deserialize(deserializer));
  }

  static void serializeVectorChatSpan(List<ChatSpan> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ChatSpan> deserializeVectorChatSpan(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ChatSpan.deserialize(deserializer));
  }

  static void serializeVectorCheckInProblem(List<CheckInProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<CheckInProblem> deserializeVectorCheckInProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => CheckInProblem.deserialize(deserializer));
  }

  static void serializeVectorChoices(List<Choices> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Choices> deserializeVectorChoices(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Choices.deserialize(deserializer));
  }

  static void serializeVectorClipHead(List<ClipHead> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ClipHead> deserializeVectorClipHead(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ClipHead.deserialize(deserializer));
  }

  static void serializeVectorClipNote(List<ClipNote> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ClipNote> deserializeVectorClipNote(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ClipNote.deserialize(deserializer));
  }

  static void serializeVectorClipPoint(List<ClipPoint> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ClipPoint> deserializeVectorClipPoint(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ClipPoint.deserialize(deserializer));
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

  static void serializeVectorConflict(List<Conflict> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Conflict> deserializeVectorConflict(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Conflict.deserialize(deserializer));
  }

  static void serializeVectorConflictVersion(List<ConflictVersion> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ConflictVersion> deserializeVectorConflictVersion(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ConflictVersion.deserialize(deserializer));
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

  static void serializeVectorDayForm(List<DayForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DayForm> deserializeVectorDayForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DayForm.deserialize(deserializer));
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

  static void serializeVectorDraftCard(List<DraftCard> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DraftCard> deserializeVectorDraftCard(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DraftCard.deserialize(deserializer));
  }

  static void serializeVectorDropForm(List<DropForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DropForm> deserializeVectorDropForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DropForm.deserialize(deserializer));
  }

  static void serializeVectorDropSet(List<DropSet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<DropSet> deserializeVectorDropSet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => DropSet.deserialize(deserializer));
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

  static void serializeVectorExerciseDay(List<ExerciseDay> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ExerciseDay> deserializeVectorExerciseDay(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ExerciseDay.deserialize(deserializer));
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

  static void serializeVectorExerciseWork(List<ExerciseWork> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ExerciseWork> deserializeVectorExerciseWork(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ExerciseWork.deserialize(deserializer));
  }

  static void serializeVectorFileNote(List<FileNote> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<FileNote> deserializeVectorFileNote(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => FileNote.deserialize(deserializer));
  }

  static void serializeVectorFirstWeight(List<FirstWeight> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<FirstWeight> deserializeVectorFirstWeight(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => FirstWeight.deserialize(deserializer));
  }

  static void serializeVectorFormulaEstimate(List<FormulaEstimate> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<FormulaEstimate> deserializeVectorFormulaEstimate(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => FormulaEstimate.deserialize(deserializer));
  }

  static void serializeVectorFoundClip(List<FoundClip> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<FoundClip> deserializeVectorFoundClip(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => FoundClip.deserialize(deserializer));
  }

  static void serializeVectorFreeExercise(List<FreeExercise> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<FreeExercise> deserializeVectorFreeExercise(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => FreeExercise.deserialize(deserializer));
  }

  static void serializeVectorFreeSuggestion(List<FreeSuggestion> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<FreeSuggestion> deserializeVectorFreeSuggestion(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => FreeSuggestion.deserialize(deserializer));
  }

  static void serializeVectorGroupForm(List<GroupForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<GroupForm> deserializeVectorGroupForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => GroupForm.deserialize(deserializer));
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

  static void serializeVectorGymProblem(List<GymProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<GymProblem> deserializeVectorGymProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => GymProblem.deserialize(deserializer));
  }

  static void serializeVectorGymView(List<GymView> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<GymView> deserializeVectorGymView(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => GymView.deserialize(deserializer));
  }

  static void serializeVectorHistoryTable(List<HistoryTable> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<HistoryTable> deserializeVectorHistoryTable(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => HistoryTable.deserialize(deserializer));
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

  static void serializeVectorIntensitySet(List<IntensitySet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<IntensitySet> deserializeVectorIntensitySet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => IntensitySet.deserialize(deserializer));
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

  static void serializeVectorLiftForm(List<LiftForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<LiftForm> deserializeVectorLiftForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => LiftForm.deserialize(deserializer));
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

  static void serializeVectorLiftProgress(List<LiftProgress> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<LiftProgress> deserializeVectorLiftProgress(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => LiftProgress.deserialize(deserializer));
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

  static void serializeVectorMilestone(List<Milestone> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Milestone> deserializeVectorMilestone(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Milestone.deserialize(deserializer));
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

  static void serializeVectorMovedDay(List<MovedDay> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MovedDay> deserializeVectorMovedDay(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MovedDay.deserialize(deserializer));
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

  static void serializeVectorMuscleExercise(List<MuscleExercise> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MuscleExercise> deserializeVectorMuscleExercise(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MuscleExercise.deserialize(deserializer));
  }

  static void serializeVectorMuscleSets(List<MuscleSets> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<MuscleSets> deserializeVectorMuscleSets(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => MuscleSets.deserialize(deserializer));
  }

  static void serializeVectorNewRecord(List<NewRecord> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<NewRecord> deserializeVectorNewRecord(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => NewRecord.deserialize(deserializer));
  }

  static void serializeVectorPalette(List<Palette> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<Palette> deserializeVectorPalette(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => Palette.deserialize(deserializer));
  }

  static void serializeVectorPaletteCheck(List<PaletteCheck> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PaletteCheck> deserializeVectorPaletteCheck(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PaletteCheck.deserialize(deserializer));
  }

  static void serializeVectorPaletteColor(List<PaletteColor> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PaletteColor> deserializeVectorPaletteColor(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PaletteColor.deserialize(deserializer));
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

  static void serializeVectorPlateChange(List<PlateChange> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlateChange> deserializeVectorPlateChange(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlateChange.deserialize(deserializer));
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

  static void serializeVectorPlatePairs(List<PlatePairs> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PlatePairs> deserializeVectorPlatePairs(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PlatePairs.deserialize(deserializer));
  }

  static void serializeVectorPrivateKind(List<PrivateKind> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<PrivateKind> deserializeVectorPrivateKind(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => PrivateKind.deserialize(deserializer));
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

  static void serializeVectorProgramProblem(List<ProgramProblem> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ProgramProblem> deserializeVectorProgramProblem(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ProgramProblem.deserialize(deserializer));
  }

  static void serializeVectorProgramUse(List<ProgramUse> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ProgramUse> deserializeVectorProgramUse(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ProgramUse.deserialize(deserializer));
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

  static void serializeVectorQueuedSet(List<QueuedSet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<QueuedSet> deserializeVectorQueuedSet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => QueuedSet.deserialize(deserializer));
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

  static void serializeVectorReleasedDay(List<ReleasedDay> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ReleasedDay> deserializeVectorReleasedDay(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ReleasedDay.deserialize(deserializer));
  }

  static void serializeVectorRepMax(List<RepMax> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RepMax> deserializeVectorRepMax(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RepMax.deserialize(deserializer));
  }

  static void serializeVectorRepRecord(List<RepRecord> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RepRecord> deserializeVectorRepRecord(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RepRecord.deserialize(deserializer));
  }

  static void serializeVectorReviewForm(List<ReviewForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ReviewForm> deserializeVectorReviewForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ReviewForm.deserialize(deserializer));
  }

  static void serializeVectorReviewedExercise(List<ReviewedExercise> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ReviewedExercise> deserializeVectorReviewedExercise(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ReviewedExercise.deserialize(deserializer));
  }

  static void serializeVectorReviewedSet(List<ReviewedSet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<ReviewedSet> deserializeVectorReviewedSet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => ReviewedSet.deserialize(deserializer));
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

  static void serializeVectorRouteHere(List<RouteHere> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RouteHere> deserializeVectorRouteHere(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RouteHere.deserialize(deserializer));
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

  static void serializeVectorRoutePart(List<RoutePart> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RoutePart> deserializeVectorRoutePart(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RoutePart.deserialize(deserializer));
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

  static void serializeVectorRuleForm(List<RuleForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<RuleForm> deserializeVectorRuleForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => RuleForm.deserialize(deserializer));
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

  static void serializeVectorSetClip(List<SetClip> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<SetClip> deserializeVectorSetClip(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => SetClip.deserialize(deserializer));
  }

  static void serializeVectorSetRef(List<SetRef> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<SetRef> deserializeVectorSetRef(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => SetRef.deserialize(deserializer));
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

  static void serializeVectorSlotForm(List<SlotForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<SlotForm> deserializeVectorSlotForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => SlotForm.deserialize(deserializer));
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

  static void serializeVectorStageForm(List<StageForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<StageForm> deserializeVectorStageForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => StageForm.deserialize(deserializer));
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

  static void serializeVectorStrengthPoint(List<StrengthPoint> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<StrengthPoint> deserializeVectorStrengthPoint(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => StrengthPoint.deserialize(deserializer));
  }

  static void serializeVectorTableCheck(List<TableCheck> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TableCheck> deserializeVectorTableCheck(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TableCheck.deserialize(deserializer));
  }

  static void serializeVectorTableColumn(List<TableColumn> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TableColumn> deserializeVectorTableColumn(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TableColumn.deserialize(deserializer));
  }

  static void serializeVectorTableIssue(List<TableIssue> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TableIssue> deserializeVectorTableIssue(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TableIssue.deserialize(deserializer));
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

  static void serializeVectorTextBlock(List<TextBlock> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TextBlock> deserializeVectorTextBlock(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TextBlock.deserialize(deserializer));
  }

  static void serializeVectorTextCell(List<TextCell> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TextCell> deserializeVectorTextCell(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TextCell.deserialize(deserializer));
  }

  static void serializeVectorTextRow(List<TextRow> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TextRow> deserializeVectorTextRow(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TextRow.deserialize(deserializer));
  }

  static void serializeVectorTrackForm(List<TrackForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TrackForm> deserializeVectorTrackForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TrackForm.deserialize(deserializer));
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

  static void serializeVectorTrackWeight(List<TrackWeight> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TrackWeight> deserializeVectorTrackWeight(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TrackWeight.deserialize(deserializer));
  }

  static void serializeVectorTrainedDay(List<TrainedDay> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TrainedDay> deserializeVectorTrainedDay(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TrainedDay.deserialize(deserializer));
  }

  static void serializeVectorTrainedWeek(List<TrainedWeek> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<TrainedWeek> deserializeVectorTrainedWeek(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => TrainedWeek.deserialize(deserializer));
  }

  static void serializeVectorVolumeWeek(List<VolumeWeek> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<VolumeWeek> deserializeVectorVolumeWeek(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => VolumeWeek.deserialize(deserializer));
  }

  static void serializeVectorWeekForm(List<WeekForm> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<WeekForm> deserializeVectorWeekForm(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => WeekForm.deserialize(deserializer));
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

  static void serializeVectorWeightRow(List<WeightRow> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<WeightRow> deserializeVectorWeightRow(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => WeightRow.deserialize(deserializer));
  }

  static void serializeVectorWorkSet(List<WorkSet> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<WorkSet> deserializeVectorWorkSet(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => WorkSet.deserialize(deserializer));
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

  static void serializeVectorYearPhase(List<YearPhase> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<YearPhase> deserializeVectorYearPhase(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => YearPhase.deserialize(deserializer));
  }

  static void serializeVectorYearSession(List<YearSession> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        item.serialize(serializer);
    }
  }

  static List<YearSession> deserializeVectorYearSession(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => YearSession.deserialize(deserializer));
  }

  static void serializeVectorBool(List<bool> value, BinarySerializer serializer) {
    serializer.serializeLength(value.length);
    for (final item in value) {
        serializer.serializeBool(item);
    }
  }

  static List<bool> deserializeVectorBool(BinaryDeserializer deserializer) {
    final length = deserializer.deserializeLength();
    return List.generate(length, (_) => deserializer.deserializeBool());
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

