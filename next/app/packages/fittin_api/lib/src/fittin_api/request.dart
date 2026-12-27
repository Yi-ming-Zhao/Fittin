// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Request {
  const Request();

  void serialize(BinarySerializer serializer);

  static Request deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return RequestAbout.load(deserializer);
      case 1: return RequestSettings.load(deserializer);
      case 2: return RequestSetUnit.load(deserializer);
      case 3: return RequestLoadBar.load(deserializer);
      case 4: return RequestSetLanguage.load(deserializer);
      case 5: return RequestHome.load(deserializer);
      case 6: return RequestPrograms.load(deserializer);
      case 7: return RequestSetup.load(deserializer);
      case 8: return RequestStartRun.load(deserializer);
      case 9: return RequestEndRun.load(deserializer);
      case 10: return RequestDay.load(deserializer);
      case 11: return RequestStartWorkout.load(deserializer);
      case 12: return RequestWorkout.load(deserializer);
      case 13: return RequestCommand.load(deserializer);
      case 14: return RequestPreview.load(deserializer);
      case 15: return RequestCommandKeeping.load(deserializer);
      case 16: return RequestHistory.load(deserializer);
      case 17: return RequestDiscarded.load(deserializer);
      case 18: return RequestDecide.load(deserializer);
      case 19: return RequestSetMax.load(deserializer);
      case 20: return RequestLoad.load(deserializer);
      case 21: return RequestExercises.load(deserializer);
      case 22: return RequestBackups.load(deserializer);
      case 23: return RequestMakeBackup.load(deserializer);
      case 24: return RequestRestoreBackup.load(deserializer);
      case 25: return RequestProgram.load(deserializer);
      case 26: return RequestMonths.load(deserializer);
      case 27: return RequestSetFormula.load(deserializer);
      case 28: return RequestSetDisplayName.load(deserializer);
      case 29: return RequestDemo.load(deserializer);
      case 30: return RequestStartPreview.load(deserializer);
      case 31: return RequestExercise.load(deserializer);
      case 32: return RequestSaveExercise.load(deserializer);
      case 33: return RequestDeleteExercise.load(deserializer);
      case 34: return RequestMilestones.load(deserializer);
      case 35: return RequestSetMilestones.load(deserializer);
      case 36: return RequestProgramForm.load(deserializer);
      case 37: return RequestCheckProgram.load(deserializer);
      case 38: return RequestSaveProgram.load(deserializer);
      case 39: return RequestCopyProgram.load(deserializer);
      case 40: return RequestRenameProgram.load(deserializer);
      case 41: return RequestDeleteProgram.load(deserializer);
      case 42: return RequestSetsText.load(deserializer);
      case 43: return RequestReadSets.load(deserializer);
      case 44: return RequestDayText.load(deserializer);
      case 45: return RequestReadDay.load(deserializer);
      case 46: return RequestShareProgram.load(deserializer);
      case 47: return RequestShareForm.load(deserializer);
      case 48: return RequestReadCode.load(deserializer);
      case 49: return RequestImportCode.load(deserializer);
      case 50: return RequestStartReview.load(deserializer);
      case 51: return RequestFiveRepMax.load(deserializer);
      case 52: return RequestResumeRun.load(deserializer);
      case 53: return RequestSkipDay.load(deserializer);
      case 54: return RequestSetWorking.load(deserializer);
      case 55: return RequestReleaseWorkout.load(deserializer);
      case 56: return RequestPreviewRelease.load(deserializer);
      case 57: return RequestStartReleased.load(deserializer);
      case 58: return RequestSkipReleased.load(deserializer);
      case 59: return RequestSetRest.load(deserializer);
      case 60: return RequestChoices.load(deserializer);
      case 61: return RequestSetLogging.load(deserializer);
      case 62: return RequestSetRestSignal.load(deserializer);
      case 63: return RequestSetPalette.load(deserializer);
      case 64: return RequestSetGlass.load(deserializer);
      case 65: return RequestCheckPalette.load(deserializer);
      case 66: return RequestSavePalette.load(deserializer);
      case 67: return RequestDeletePalette.load(deserializer);
      case 68: return RequestGyms.load(deserializer);
      case 69: return RequestSaveGym.load(deserializer);
      case 70: return RequestUseGym.load(deserializer);
      case 71: return RequestDeleteGym.load(deserializer);
      case 72: return RequestGymSample.load(deserializer);
      case 73: return RequestConvert.load(deserializer);
      case 74: return RequestExerciseUse.load(deserializer);
      case 75: return RequestData.load(deserializer);
      case 76: return RequestBackupContents.load(deserializer);
      case 77: return RequestExport.load(deserializer);
      case 78: return RequestDeleteEverything.load(deserializer);
      case 79: return RequestSetWarmUps.load(deserializer);
      case 80: return RequestProgress.load(deserializer);
      case 81: return RequestExerciseProgress.load(deserializer);
      case 82: return RequestMilestoneFeed.load(deserializer);
      case 83: return RequestMilestonesSeen.load(deserializer);
      case 84: return RequestVolume.load(deserializer);
      case 85: return RequestMuscleLoad.load(deserializer);
      case 86: return RequestWorkSets.load(deserializer);
      case 87: return RequestTrainingDays.load(deserializer);
      case 88: return RequestWorkoutsBetween.load(deserializer);
      case 89: return RequestPreviewHistory.load(deserializer);
      case 90: return RequestImportHistory.load(deserializer);
      case 91: return RequestYearPlan.load(deserializer);
      case 92: return RequestPreviewYear.load(deserializer);
      case 93: return RequestChangeYear.load(deserializer);
      case 94: return RequestReviewPeriod.load(deserializer);
      case 95: return RequestRelativeIntensity.load(deserializer);
      case 96: return RequestReviewQueue.load(deserializer);
      case 97: return RequestMarkReviewed.load(deserializer);
      case 98: return RequestFileContents.load(deserializer);
      case 99: return RequestTakeFile.load(deserializer);
      case 100: return RequestBody.load(deserializer);
      case 101: return RequestSetBodyUnit.load(deserializer);
      case 102: return RequestSaveMeasurement.load(deserializer);
      case 103: return RequestDeleteMeasurement.load(deserializer);
      case 104: return RequestPhotos.load(deserializer);
      case 105: return RequestSavePhoto.load(deserializer);
      case 106: return RequestDeletePhoto.load(deserializer);
      case 107: return RequestCardio.load(deserializer);
      case 108: return RequestCardioActivities.load(deserializer);
      case 109: return RequestSaveCardioActivity.load(deserializer);
      case 110: return RequestDeleteCardioActivity.load(deserializer);
      case 111: return RequestCardioRecords.load(deserializer);
      case 112: return RequestCardioRecord.load(deserializer);
      case 113: return RequestSaveCardioRecord.load(deserializer);
      case 114: return RequestDeleteCardioRecord.load(deserializer);
      case 115: return RequestStartRecording.load(deserializer);
      case 116: return RequestRecord.load(deserializer);
      case 117: return RequestRecording.load(deserializer);
      case 118: return RequestDiscardRecording.load(deserializer);
      case 119: return RequestSaveRecording.load(deserializer);
      case 120: return RequestRoute.load(deserializer);
      case 121: return RequestRouteMap.load(deserializer);
      case 122: return RequestExportRoute.load(deserializer);
      case 123: return RequestDeleteRoute.load(deserializer);
      case 124: return RequestRoutes.load(deserializer);
      case 125: return RequestImportFile.load(deserializer);
      case 126: return RequestImportColumns.load(deserializer);
      case 127: return RequestImportRecords.load(deserializer);
      case 128: return RequestFormView.load(deserializer);
      case 129: return RequestKeepDraft.load(deserializer);
      case 130: return RequestDraft.load(deserializer);
      case 131: return RequestDrafts.load(deserializer);
      case 132: return RequestDropDraft.load(deserializer);
      case 133: return RequestPattern.load(deserializer);
      case 134: return RequestApplyPattern.load(deserializer);
      case 135: return RequestQrCode.load(deserializer);
      case 136: return RequestFreeSuggestions.load(deserializer);
      case 137: return RequestStartFree.load(deserializer);
      case 138: return RequestAgent.load(deserializer);
      case 139: return RequestSaveAgentSetup.load(deserializer);
      case 140: return RequestClearAgentSetup.load(deserializer);
      case 141: return RequestTestAgent.load(deserializer);
      case 142: return RequestAgentPiece.load(deserializer);
      case 143: return RequestAgentEnded.load(deserializer);
      case 144: return RequestChats.load(deserializer);
      case 145: return RequestChat.load(deserializer);
      case 146: return RequestDeleteChat.load(deserializer);
      case 147: return RequestAskAgent.load(deserializer);
      case 148: return RequestStopAgent.load(deserializer);
      case 149: return RequestResumeAgent.load(deserializer);
      case 150: return RequestDecideProposal.load(deserializer);
      case 151: return RequestUndoProposal.load(deserializer);
      case 152: return RequestAgentChanges.load(deserializer);
      case 153: return RequestSetAgentRemembers.load(deserializer);
      case 154: return RequestSaveAgentPreference.load(deserializer);
      case 155: return RequestDeleteAgentPreference.load(deserializer);
      case 156: return RequestAgentDiagnostics.load(deserializer);
      case 157: return RequestAccount.load(deserializer);
      case 158: return RequestOpenAccount.load(deserializer);
      case 159: return RequestSwitchAccount.load(deserializer);
      case 160: return RequestLeaveAccount.load(deserializer);
      case 161: return RequestSyncCall.load(deserializer);
      case 162: return RequestSyncAnswer.load(deserializer);
      case 163: return RequestConflicts.load(deserializer);
      case 164: return RequestSettle.load(deserializer);
      case 165: return RequestReadPlanTable.load(deserializer);
      case 166: return RequestProgramPage.load(deserializer);
      case 167: return RequestDayEvent.load(deserializer);
      case 168: return RequestCheckWeight.load(deserializer);
      case 169: return RequestSaveSetup.load(deserializer);
      case 170: return RequestCheckIn.load(deserializer);
      case 171: return RequestSaveCheckIn.load(deserializer);
      case 172: return RequestPrivateEntry.load(deserializer);
      case 173: return RequestSavePrivateEntry.load(deserializer);
      case 174: return RequestClearCheckIn.load(deserializer);
      case 175: return RequestCardioWeeks.load(deserializer);
      case 176: return RequestSetClips.load(deserializer);
      case 177: return RequestSaveSetClip.load(deserializer);
      case 178: return RequestDeleteSetClip.load(deserializer);
      case 179: return RequestLooseClips.load(deserializer);
      case 180: return RequestClipAngle.load(deserializer);
      case 181: return RequestClipHeads.load(deserializer);
      case 182: return RequestFindClips.load(deserializer);
      case 183: return RequestRoutesHere.load(deserializer);
      case 184: return RequestRouteToSend.load(deserializer);
      case 185: return RequestTakeRoute.load(deserializer);
      default: throw Exception('Unknown variant index for Request: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Request bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Request.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class RequestAbout extends Request {
  const RequestAbout(
  ) : super();

  static RequestAbout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAbout(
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

    return other is RequestAbout;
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

    return fullString ?? 'RequestAbout';
  }
}

@immutable
class RequestSettings extends Request {
  const RequestSettings(
  ) : super();

  static RequestSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSettings(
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

    return other is RequestSettings;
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

    return fullString ?? 'RequestSettings';
  }
}

@immutable
class RequestSetUnit extends Request {
  const RequestSetUnit({
    required this.unit,
  }) : super();

  static RequestSetUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetUnit(
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WeightUnit unit;

  RequestSetUnit copyWith({
    WeightUnit? unit,
  }) {
    return RequestSetUnit(
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    unit.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetUnit
      && unit == other.unit;
  }

  @override
  int get hashCode => unit.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetUnit';
  }
}

@immutable
class RequestLoadBar extends Request {
  const RequestLoadBar({
    required this.wanted,
  }) : super();

  static RequestLoadBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLoadBar(
      wanted: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight wanted;

  RequestLoadBar copyWith({
    Weight? wanted,
  }) {
    return RequestLoadBar(
      wanted: wanted ?? this.wanted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    wanted.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLoadBar
      && wanted == other.wanted;
  }

  @override
  int get hashCode => wanted.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'wanted: $wanted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestLoadBar';
  }
}

@immutable
class RequestSetLanguage extends Request {
  const RequestSetLanguage({
    required this.language,
  }) : super();

  static RequestSetLanguage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetLanguage(
      language: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String language;

  RequestSetLanguage copyWith({
    String? language,
  }) {
    return RequestSetLanguage(
      language: language ?? this.language,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(language);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetLanguage
      && language == other.language;
  }

  @override
  int get hashCode => language.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'language: $language'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetLanguage';
  }
}

@immutable
class RequestHome extends Request {
  const RequestHome(
  ) : super();

  static RequestHome load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestHome(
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

    return other is RequestHome;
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

    return fullString ?? 'RequestHome';
  }
}

@immutable
class RequestPrograms extends Request {
  const RequestPrograms(
  ) : super();

  static RequestPrograms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPrograms(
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

    return other is RequestPrograms;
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

    return fullString ?? 'RequestPrograms';
  }
}

@immutable
class RequestSetup extends Request {
  const RequestSetup({
    required this.program,
  }) : super();

  static RequestSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetup(
      program: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;

  RequestSetup copyWith({
    String? program,
  }) {
    return RequestSetup(
      program: program ?? this.program,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeString(program);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetup
      && program == other.program;
  }

  @override
  int get hashCode => program.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetup';
  }
}

@immutable
class RequestStartRun extends Request {
  const RequestStartRun({
    required this.id,
    required this.program,
    required this.maxes,
    required this.weights,
  }) : super();

  static RequestStartRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartRun(
      id: deserializer.deserializeString(),
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
      weights: TraitHelpers.deserializeVectorTrackWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String program;
  final List<LiftMax> maxes;
  final List<TrackWeight> weights;

  RequestStartRun copyWith({
    String? id,
    String? program,
    List<LiftMax>? maxes,
    List<TrackWeight>? weights,
  }) {
    return RequestStartRun(
      id: id ?? this.id,
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
      weights: weights ?? this.weights,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeString(id);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    TraitHelpers.serializeVectorTrackWeight(weights, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartRun
      && id == other.id
      && program == other.program
      && listEquals(maxes, other.maxes)
      && listEquals(weights, other.weights);
  }

  @override
  int get hashCode => Object.hash(
        id,
        program,
        maxes,
        weights,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'program: $program, '
        'maxes: $maxes, '
        'weights: $weights'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartRun';
  }
}

@immutable
class RequestEndRun extends Request {
  const RequestEndRun({
    required this.run,
  }) : super();

  static RequestEndRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestEndRun(
      run: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String run;

  RequestEndRun copyWith({
    String? run,
  }) {
    return RequestEndRun(
      run: run ?? this.run,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.serializeString(run);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestEndRun
      && run == other.run;
  }

  @override
  int get hashCode => run.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'run: $run'
        ')';
      return true;
    }());

    return fullString ?? 'RequestEndRun';
  }
}

@immutable
class RequestDay extends Request {
  const RequestDay({
    required this.day,
  }) : super();

  static RequestDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDay(
      day: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int day;

  RequestDay copyWith({
    int? day,
  }) {
    return RequestDay(
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.serializeUint32(day);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDay
      && day == other.day;
  }

  @override
  int get hashCode => day.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDay';
  }
}

@immutable
class RequestStartWorkout extends Request {
  const RequestStartWorkout({
    required this.id,
    this.day,
  }) : super();

  static RequestStartWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartWorkout(
      id: deserializer.deserializeString(),
      day: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int? day;

  RequestStartWorkout copyWith({
    String? id,
    int? Function()? day,
  }) {
    return RequestStartWorkout(
      id: id ?? this.id,
      day: day == null ? this.day : day(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionU32(day, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartWorkout
      && id == other.id
      && day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        id,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartWorkout';
  }
}

@immutable
class RequestWorkout extends Request {
  const RequestWorkout({
    required this.id,
  }) : super();

  static RequestWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestWorkout(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestWorkout copyWith({
    String? id,
  }) {
    return RequestWorkout(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestWorkout
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestWorkout';
  }
}

@immutable
class RequestCommand extends Request {
  const RequestCommand({
    required this.workout,
    required this.id,
    required this.changes,
  }) : super();

  static RequestCommand load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCommand(
      workout: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
      changes: TraitHelpers.deserializeVectorChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String id;
  final List<Change> changes;

  RequestCommand copyWith({
    String? workout,
    String? id,
    List<Change>? changes,
  }) {
    return RequestCommand(
      workout: workout ?? this.workout,
      id: id ?? this.id,
      changes: changes ?? this.changes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.serializeString(workout);
    serializer.serializeString(id);
    TraitHelpers.serializeVectorChange(changes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCommand
      && workout == other.workout
      && id == other.id
      && listEquals(changes, other.changes);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        id,
        changes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'id: $id, '
        'changes: $changes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCommand';
  }
}

@immutable
class RequestPreview extends Request {
  const RequestPreview({
    required this.workout,
    required this.changes,
  }) : super();

  static RequestPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPreview(
      workout: deserializer.deserializeString(),
      changes: TraitHelpers.deserializeVectorChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final List<Change> changes;

  RequestPreview copyWith({
    String? workout,
    List<Change>? changes,
  }) {
    return RequestPreview(
      workout: workout ?? this.workout,
      changes: changes ?? this.changes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.serializeString(workout);
    TraitHelpers.serializeVectorChange(changes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPreview
      && workout == other.workout
      && listEquals(changes, other.changes);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        changes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'changes: $changes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPreview';
  }
}

@immutable
class RequestCommandKeeping extends Request {
  const RequestCommandKeeping({
    required this.workout,
    required this.id,
    required this.changes,
  }) : super();

  static RequestCommandKeeping load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCommandKeeping(
      workout: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
      changes: TraitHelpers.deserializeVectorChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String id;
  final List<Change> changes;

  RequestCommandKeeping copyWith({
    String? workout,
    String? id,
    List<Change>? changes,
  }) {
    return RequestCommandKeeping(
      workout: workout ?? this.workout,
      id: id ?? this.id,
      changes: changes ?? this.changes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    serializer.serializeString(workout);
    serializer.serializeString(id);
    TraitHelpers.serializeVectorChange(changes, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCommandKeeping
      && workout == other.workout
      && id == other.id
      && listEquals(changes, other.changes);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        id,
        changes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'id: $id, '
        'changes: $changes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCommandKeeping';
  }
}

@immutable
class RequestHistory extends Request {
  const RequestHistory({
    this.before,
    required this.limit,
  }) : super();

  static RequestHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestHistory(
      before: TraitHelpers.deserializeOptionF64(deserializer),
      limit: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double? before;
  final int limit;

  RequestHistory copyWith({
    double? Function()? before,
    int? limit,
  }) {
    return RequestHistory(
      before: before == null ? this.before : before(),
      limit: limit ?? this.limit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    TraitHelpers.serializeOptionF64(before, serializer);
    serializer.serializeUint32(limit);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestHistory
      && before == other.before
      && limit == other.limit;
  }

  @override
  int get hashCode => Object.hash(
        before,
        limit,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'before: $before, '
        'limit: $limit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestHistory';
  }
}

@immutable
class RequestDiscarded extends Request {
  const RequestDiscarded(
  ) : super();

  static RequestDiscarded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDiscarded(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDiscarded;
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

    return fullString ?? 'RequestDiscarded';
  }
}

@immutable
class RequestDecide extends Request {
  const RequestDecide({
    required this.id,
    required this.proposal,
    required this.accept,
  }) : super();

  static RequestDecide load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDecide(
      id: deserializer.deserializeString(),
      proposal: deserializer.deserializeString(),
      accept: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String proposal;
  final bool accept;

  RequestDecide copyWith({
    String? id,
    String? proposal,
    bool? accept,
  }) {
    return RequestDecide(
      id: id ?? this.id,
      proposal: proposal ?? this.proposal,
      accept: accept ?? this.accept,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    serializer.serializeString(id);
    serializer.serializeString(proposal);
    serializer.serializeBool(accept);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDecide
      && id == other.id
      && proposal == other.proposal
      && accept == other.accept;
  }

  @override
  int get hashCode => Object.hash(
        id,
        proposal,
        accept,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'proposal: $proposal, '
        'accept: $accept'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDecide';
  }
}

@immutable
class RequestSetMax extends Request {
  const RequestSetMax({
    required this.id,
    required this.lift,
    required this.max,
  }) : super();

  static RequestSetMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetMax(
      id: deserializer.deserializeString(),
      lift: deserializer.deserializeString(),
      max: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String lift;
  final Weight max;

  RequestSetMax copyWith({
    String? id,
    String? lift,
    Weight? max,
  }) {
    return RequestSetMax(
      id: id ?? this.id,
      lift: lift ?? this.lift,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    serializer.serializeString(id);
    serializer.serializeString(lift);
    max.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetMax
      && id == other.id
      && lift == other.lift
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        id,
        lift,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'lift: $lift, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetMax';
  }
}

@immutable
class RequestLoad extends Request {
  const RequestLoad({
    required this.exercise,
    required this.wanted,
    required this.pick,
  }) : super();

  static RequestLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLoad(
      exercise: deserializer.deserializeString(),
      wanted: Weight.deserialize(deserializer),
      pick: Pick.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final Weight wanted;
  final Pick pick;

  RequestLoad copyWith({
    String? exercise,
    Weight? wanted,
    Pick? pick,
  }) {
    return RequestLoad(
      exercise: exercise ?? this.exercise,
      wanted: wanted ?? this.wanted,
      pick: pick ?? this.pick,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    serializer.serializeString(exercise);
    wanted.serialize(serializer);
    pick.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLoad
      && exercise == other.exercise
      && wanted == other.wanted
      && pick == other.pick;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        wanted,
        pick,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'wanted: $wanted, '
        'pick: $pick'
        ')';
      return true;
    }());

    return fullString ?? 'RequestLoad';
  }
}

@immutable
class RequestExercises extends Request {
  const RequestExercises({
    required this.query,
    this.equipment,
    this.muscle,
  }) : super();

  static RequestExercises load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExercises(
      query: deserializer.deserializeString(),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      muscle: TraitHelpers.deserializeOptionMuscle(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String query;
  final EquipmentKind? equipment;
  final Muscle? muscle;

  RequestExercises copyWith({
    String? query,
    EquipmentKind? Function()? equipment,
    Muscle? Function()? muscle,
  }) {
    return RequestExercises(
      query: query ?? this.query,
      equipment: equipment == null ? this.equipment : equipment(),
      muscle: muscle == null ? this.muscle : muscle(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    serializer.serializeString(query);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    TraitHelpers.serializeOptionMuscle(muscle, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExercises
      && query == other.query
      && equipment == other.equipment
      && muscle == other.muscle;
  }

  @override
  int get hashCode => Object.hash(
        query,
        equipment,
        muscle,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'query: $query, '
        'equipment: $equipment, '
        'muscle: $muscle'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExercises';
  }
}

@immutable
class RequestBackups extends Request {
  const RequestBackups(
  ) : super();

  static RequestBackups load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestBackups(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestBackups;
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

    return fullString ?? 'RequestBackups';
  }
}

@immutable
class RequestMakeBackup extends Request {
  const RequestMakeBackup(
  ) : super();

  static RequestMakeBackup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMakeBackup(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMakeBackup;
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

    return fullString ?? 'RequestMakeBackup';
  }
}

@immutable
class RequestRestoreBackup extends Request {
  const RequestRestoreBackup({
    required this.name,
  }) : super();

  static RequestRestoreBackup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRestoreBackup(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  RequestRestoreBackup copyWith({
    String? name,
  }) {
    return RequestRestoreBackup(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRestoreBackup
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRestoreBackup';
  }
}

@immutable
class RequestProgram extends Request {
  const RequestProgram({
    required this.id,
  }) : super();

  static RequestProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestProgram(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestProgram copyWith({
    String? id,
  }) {
    return RequestProgram(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(25);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestProgram
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestProgram';
  }
}

@immutable
class RequestMonths extends Request {
  const RequestMonths({
    required this.offsetMinutes,
  }) : super();

  static RequestMonths load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMonths(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestMonths copyWith({
    int? offsetMinutes,
  }) {
    return RequestMonths(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(26);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMonths
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestMonths';
  }
}

@immutable
class RequestSetFormula extends Request {
  const RequestSetFormula({
    required this.formula,
  }) : super();

  static RequestSetFormula load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetFormula(
      formula: Formula.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Formula formula;

  RequestSetFormula copyWith({
    Formula? formula,
  }) {
    return RequestSetFormula(
      formula: formula ?? this.formula,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(27);
    formula.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetFormula
      && formula == other.formula;
  }

  @override
  int get hashCode => formula.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'formula: $formula'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetFormula';
  }
}

@immutable
class RequestSetDisplayName extends Request {
  const RequestSetDisplayName({
    required this.name,
  }) : super();

  static RequestSetDisplayName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetDisplayName(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  RequestSetDisplayName copyWith({
    String? name,
  }) {
    return RequestSetDisplayName(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(28);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetDisplayName
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetDisplayName';
  }
}

@immutable
class RequestDemo extends Request {
  const RequestDemo({
    required this.now,
    required this.offsetMinutes,
  }) : super();

  static RequestDemo load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDemo(
      now: deserializer.deserializeFloat64(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double now;
  final int offsetMinutes;

  RequestDemo copyWith({
    double? now,
    int? offsetMinutes,
  }) {
    return RequestDemo(
      now: now ?? this.now,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(29);
    serializer.serializeFloat64(now);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDemo
      && now == other.now
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        now,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'now: $now, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDemo';
  }
}

@immutable
class RequestStartPreview extends Request {
  const RequestStartPreview({
    required this.program,
    required this.maxes,
    required this.weights,
  }) : super();

  static RequestStartPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartPreview(
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
      weights: TraitHelpers.deserializeVectorTrackWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;
  final List<LiftMax> maxes;
  final List<TrackWeight> weights;

  RequestStartPreview copyWith({
    String? program,
    List<LiftMax>? maxes,
    List<TrackWeight>? weights,
  }) {
    return RequestStartPreview(
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
      weights: weights ?? this.weights,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(30);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    TraitHelpers.serializeVectorTrackWeight(weights, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartPreview
      && program == other.program
      && listEquals(maxes, other.maxes)
      && listEquals(weights, other.weights);
  }

  @override
  int get hashCode => Object.hash(
        program,
        maxes,
        weights,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'maxes: $maxes, '
        'weights: $weights'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartPreview';
  }
}

@immutable
class RequestExercise extends Request {
  const RequestExercise({
    required this.id,
  }) : super();

  static RequestExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExercise(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestExercise copyWith({
    String? id,
  }) {
    return RequestExercise(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(31);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExercise
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExercise';
  }
}

@immutable
class RequestSaveExercise extends Request {
  const RequestSaveExercise({
    required this.id,
    required this.form,
    this.copiedFrom,
  }) : super();

  static RequestSaveExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveExercise(
      id: deserializer.deserializeString(),
      form: ExerciseForm.deserialize(deserializer),
      copiedFrom: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final ExerciseForm form;
  final String? copiedFrom;

  RequestSaveExercise copyWith({
    String? id,
    ExerciseForm? form,
    String? Function()? copiedFrom,
  }) {
    return RequestSaveExercise(
      id: id ?? this.id,
      form: form ?? this.form,
      copiedFrom: copiedFrom == null ? this.copiedFrom : copiedFrom(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(32);
    serializer.serializeString(id);
    form.serialize(serializer);
    TraitHelpers.serializeOptionStr(copiedFrom, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveExercise
      && id == other.id
      && form == other.form
      && copiedFrom == other.copiedFrom;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
        copiedFrom,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form, '
        'copiedFrom: $copiedFrom'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveExercise';
  }
}

@immutable
class RequestDeleteExercise extends Request {
  const RequestDeleteExercise({
    required this.id,
  }) : super();

  static RequestDeleteExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteExercise(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteExercise copyWith({
    String? id,
  }) {
    return RequestDeleteExercise(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(33);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteExercise
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteExercise';
  }
}

@immutable
class RequestMilestones extends Request {
  const RequestMilestones(
  ) : super();

  static RequestMilestones load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMilestones(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(34);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMilestones;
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

    return fullString ?? 'RequestMilestones';
  }
}

@immutable
class RequestSetMilestones extends Request {
  const RequestSetMilestones({
    required this.exercises,
  }) : super();

  static RequestSetMilestones load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetMilestones(
      exercises: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<String> exercises;

  RequestSetMilestones copyWith({
    List<String>? exercises,
  }) {
    return RequestSetMilestones(
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(35);
    TraitHelpers.serializeVectorStr(exercises, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetMilestones
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => exercises.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetMilestones';
  }
}

@immutable
class RequestProgramForm extends Request {
  const RequestProgramForm({
    this.id,
  }) : super();

  static RequestProgramForm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestProgramForm(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestProgramForm copyWith({
    String? Function()? id,
  }) {
    return RequestProgramForm(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(36);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestProgramForm
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestProgramForm';
  }
}

@immutable
class RequestCheckProgram extends Request {
  const RequestCheckProgram({
    required this.form,
  }) : super();

  static RequestCheckProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCheckProgram(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestCheckProgram copyWith({
    ProgramForm? form,
  }) {
    return RequestCheckProgram(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(37);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCheckProgram
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCheckProgram';
  }
}

@immutable
class RequestSaveProgram extends Request {
  const RequestSaveProgram({
    required this.form,
    required this.newId,
    required this.asCopy,
  }) : super();

  static RequestSaveProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveProgram(
      form: ProgramForm.deserialize(deserializer),
      newId: deserializer.deserializeString(),
      asCopy: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;
  final String newId;
  final bool asCopy;

  RequestSaveProgram copyWith({
    ProgramForm? form,
    String? newId,
    bool? asCopy,
  }) {
    return RequestSaveProgram(
      form: form ?? this.form,
      newId: newId ?? this.newId,
      asCopy: asCopy ?? this.asCopy,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(38);
    form.serialize(serializer);
    serializer.serializeString(newId);
    serializer.serializeBool(asCopy);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveProgram
      && form == other.form
      && newId == other.newId
      && asCopy == other.asCopy;
  }

  @override
  int get hashCode => Object.hash(
        form,
        newId,
        asCopy,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form, '
        'newId: $newId, '
        'asCopy: $asCopy'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveProgram';
  }
}

@immutable
class RequestCopyProgram extends Request {
  const RequestCopyProgram({
    required this.id,
    required this.newId,
  }) : super();

  static RequestCopyProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCopyProgram(
      id: deserializer.deserializeString(),
      newId: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String newId;

  RequestCopyProgram copyWith({
    String? id,
    String? newId,
  }) {
    return RequestCopyProgram(
      id: id ?? this.id,
      newId: newId ?? this.newId,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(39);
    serializer.serializeString(id);
    serializer.serializeString(newId);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCopyProgram
      && id == other.id
      && newId == other.newId;
  }

  @override
  int get hashCode => Object.hash(
        id,
        newId,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'newId: $newId'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCopyProgram';
  }
}

@immutable
class RequestRenameProgram extends Request {
  const RequestRenameProgram({
    required this.id,
    required this.name,
  }) : super();

  static RequestRenameProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRenameProgram(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String name;

  RequestRenameProgram copyWith({
    String? id,
    String? name,
  }) {
    return RequestRenameProgram(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(40);
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRenameProgram
      && id == other.id
      && name == other.name;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRenameProgram';
  }
}

@immutable
class RequestDeleteProgram extends Request {
  const RequestDeleteProgram({
    required this.id,
  }) : super();

  static RequestDeleteProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteProgram(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteProgram copyWith({
    String? id,
  }) {
    return RequestDeleteProgram(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(41);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteProgram
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteProgram';
  }
}

@immutable
class RequestSetsText extends Request {
  const RequestSetsText({
    required this.groups,
  }) : super();

  static RequestSetsText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetsText(
      groups: TraitHelpers.deserializeVectorGroupForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<GroupForm> groups;

  RequestSetsText copyWith({
    List<GroupForm>? groups,
  }) {
    return RequestSetsText(
      groups: groups ?? this.groups,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(42);
    TraitHelpers.serializeVectorGroupForm(groups, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetsText
      && listEquals(groups, other.groups);
  }

  @override
  int get hashCode => groups.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'groups: $groups'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetsText';
  }
}

@immutable
class RequestReadSets extends Request {
  const RequestReadSets({
    required this.text,
  }) : super();

  static RequestReadSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadSets(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  RequestReadSets copyWith({
    String? text,
  }) {
    return RequestReadSets(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(43);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadSets
      && text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadSets';
  }
}

@immutable
class RequestDayText extends Request {
  const RequestDayText({
    required this.day,
  }) : super();

  static RequestDayText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDayText(
      day: DayForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final DayForm day;

  RequestDayText copyWith({
    DayForm? day,
  }) {
    return RequestDayText(
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(44);
    day.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDayText
      && day == other.day;
  }

  @override
  int get hashCode => day.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDayText';
  }
}

@immutable
class RequestReadDay extends Request {
  const RequestReadDay({
    required this.text,
    required this.day,
  }) : super();

  static RequestReadDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadDay(
      text: deserializer.deserializeString(),
      day: DayForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;
  final DayForm day;

  RequestReadDay copyWith({
    String? text,
    DayForm? day,
  }) {
    return RequestReadDay(
      text: text ?? this.text,
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(45);
    serializer.serializeString(text);
    day.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadDay
      && text == other.text
      && day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        text,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text, '
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadDay';
  }
}

@immutable
class RequestShareProgram extends Request {
  const RequestShareProgram({
    required this.id,
  }) : super();

  static RequestShareProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestShareProgram(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestShareProgram copyWith({
    String? id,
  }) {
    return RequestShareProgram(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(46);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestShareProgram
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestShareProgram';
  }
}

@immutable
class RequestShareForm extends Request {
  const RequestShareForm({
    required this.form,
  }) : super();

  static RequestShareForm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestShareForm(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestShareForm copyWith({
    ProgramForm? form,
  }) {
    return RequestShareForm(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(47);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestShareForm
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestShareForm';
  }
}

@immutable
class RequestReadCode extends Request {
  const RequestReadCode({
    required this.code,
  }) : super();

  static RequestReadCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadCode(
      code: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String code;

  RequestReadCode copyWith({
    String? code,
  }) {
    return RequestReadCode(
      code: code ?? this.code,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(48);
    serializer.serializeString(code);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadCode
      && code == other.code;
  }

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'code: $code'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadCode';
  }
}

@immutable
class RequestImportCode extends Request {
  const RequestImportCode({
    required this.code,
    required this.newId,
  }) : super();

  static RequestImportCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportCode(
      code: deserializer.deserializeString(),
      newId: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String code;
  final String newId;

  RequestImportCode copyWith({
    String? code,
    String? newId,
  }) {
    return RequestImportCode(
      code: code ?? this.code,
      newId: newId ?? this.newId,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(49);
    serializer.serializeString(code);
    serializer.serializeString(newId);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportCode
      && code == other.code
      && newId == other.newId;
  }

  @override
  int get hashCode => Object.hash(
        code,
        newId,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'code: $code, '
        'newId: $newId'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportCode';
  }
}

@immutable
class RequestStartReview extends Request {
  const RequestStartReview({
    required this.program,
    required this.maxes,
    required this.weights,
  }) : super();

  static RequestStartReview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartReview(
      program: deserializer.deserializeString(),
      maxes: TraitHelpers.deserializeVectorLiftMax(deserializer),
      weights: TraitHelpers.deserializeVectorTrackWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String program;
  final List<LiftMax> maxes;
  final List<TrackWeight> weights;

  RequestStartReview copyWith({
    String? program,
    List<LiftMax>? maxes,
    List<TrackWeight>? weights,
  }) {
    return RequestStartReview(
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
      weights: weights ?? this.weights,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(50);
    serializer.serializeString(program);
    TraitHelpers.serializeVectorLiftMax(maxes, serializer);
    TraitHelpers.serializeVectorTrackWeight(weights, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartReview
      && program == other.program
      && listEquals(maxes, other.maxes)
      && listEquals(weights, other.weights);
  }

  @override
  int get hashCode => Object.hash(
        program,
        maxes,
        weights,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'maxes: $maxes, '
        'weights: $weights'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartReview';
  }
}

@immutable
class RequestFiveRepMax extends Request {
  const RequestFiveRepMax({
    required this.oneRepMax,
  }) : super();

  static RequestFiveRepMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFiveRepMax(
      oneRepMax: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight oneRepMax;

  RequestFiveRepMax copyWith({
    Weight? oneRepMax,
  }) {
    return RequestFiveRepMax(
      oneRepMax: oneRepMax ?? this.oneRepMax,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(51);
    oneRepMax.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFiveRepMax
      && oneRepMax == other.oneRepMax;
  }

  @override
  int get hashCode => oneRepMax.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'oneRepMax: $oneRepMax'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFiveRepMax';
  }
}

@immutable
class RequestResumeRun extends Request {
  const RequestResumeRun({
    required this.run,
  }) : super();

  static RequestResumeRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestResumeRun(
      run: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String run;

  RequestResumeRun copyWith({
    String? run,
  }) {
    return RequestResumeRun(
      run: run ?? this.run,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(52);
    serializer.serializeString(run);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestResumeRun
      && run == other.run;
  }

  @override
  int get hashCode => run.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'run: $run'
        ')';
      return true;
    }());

    return fullString ?? 'RequestResumeRun';
  }
}

@immutable
class RequestSkipDay extends Request {
  const RequestSkipDay({
    required this.id,
    required this.day,
  }) : super();

  static RequestSkipDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSkipDay(
      id: deserializer.deserializeString(),
      day: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int day;

  RequestSkipDay copyWith({
    String? id,
    int? day,
  }) {
    return RequestSkipDay(
      id: id ?? this.id,
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(53);
    serializer.serializeString(id);
    serializer.serializeUint32(day);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSkipDay
      && id == other.id
      && day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        id,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSkipDay';
  }
}

@immutable
class RequestSetWorking extends Request {
  const RequestSetWorking({
    required this.id,
    required this.track,
    required this.weight,
  }) : super();

  static RequestSetWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetWorking(
      id: deserializer.deserializeString(),
      track: deserializer.deserializeString(),
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String track;
  final Weight weight;

  RequestSetWorking copyWith({
    String? id,
    String? track,
    Weight? weight,
  }) {
    return RequestSetWorking(
      id: id ?? this.id,
      track: track ?? this.track,
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(54);
    serializer.serializeString(id);
    serializer.serializeString(track);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetWorking
      && id == other.id
      && track == other.track
      && weight == other.weight;
  }

  @override
  int get hashCode => Object.hash(
        id,
        track,
        weight,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'track: $track, '
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetWorking';
  }
}

@immutable
class RequestReleaseWorkout extends Request {
  const RequestReleaseWorkout({
    required this.workout,
    required this.id,
  }) : super();

  static RequestReleaseWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReleaseWorkout(
      workout: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String id;

  RequestReleaseWorkout copyWith({
    String? workout,
    String? id,
  }) {
    return RequestReleaseWorkout(
      workout: workout ?? this.workout,
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(55);
    serializer.serializeString(workout);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReleaseWorkout
      && workout == other.workout
      && id == other.id;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        id,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReleaseWorkout';
  }
}

@immutable
class RequestPreviewRelease extends Request {
  const RequestPreviewRelease({
    required this.workout,
  }) : super();

  static RequestPreviewRelease load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPreviewRelease(
      workout: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;

  RequestPreviewRelease copyWith({
    String? workout,
  }) {
    return RequestPreviewRelease(
      workout: workout ?? this.workout,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(56);
    serializer.serializeString(workout);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPreviewRelease
      && workout == other.workout;
  }

  @override
  int get hashCode => workout.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPreviewRelease';
  }
}

@immutable
class RequestStartReleased extends Request {
  const RequestStartReleased({
    required this.id,
    required this.at,
  }) : super();

  static RequestStartReleased load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartReleased(
      id: deserializer.deserializeString(),
      at: DayPlace.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final DayPlace at;

  RequestStartReleased copyWith({
    String? id,
    DayPlace? at,
  }) {
    return RequestStartReleased(
      id: id ?? this.id,
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(57);
    serializer.serializeString(id);
    at.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartReleased
      && id == other.id
      && at == other.at;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartReleased';
  }
}

@immutable
class RequestSkipReleased extends Request {
  const RequestSkipReleased({
    required this.id,
    required this.at,
  }) : super();

  static RequestSkipReleased load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSkipReleased(
      id: deserializer.deserializeString(),
      at: DayPlace.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final DayPlace at;

  RequestSkipReleased copyWith({
    String? id,
    DayPlace? at,
  }) {
    return RequestSkipReleased(
      id: id ?? this.id,
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(58);
    serializer.serializeString(id);
    at.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSkipReleased
      && id == other.id
      && at == other.at;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSkipReleased';
  }
}

@immutable
class RequestSetRest extends Request {
  const RequestSetRest({
    required this.exercise,
    this.seconds,
  }) : super();

  static RequestSetRest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetRest(
      exercise: deserializer.deserializeString(),
      seconds: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final int? seconds;

  RequestSetRest copyWith({
    String? exercise,
    int? Function()? seconds,
  }) {
    return RequestSetRest(
      exercise: exercise ?? this.exercise,
      seconds: seconds == null ? this.seconds : seconds(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(59);
    serializer.serializeString(exercise);
    TraitHelpers.serializeOptionU32(seconds, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetRest
      && exercise == other.exercise
      && seconds == other.seconds;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        seconds,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'seconds: $seconds'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetRest';
  }
}

@immutable
class RequestChoices extends Request {
  const RequestChoices({
    this.insteadOf,
  }) : super();

  static RequestChoices load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestChoices(
      insteadOf: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? insteadOf;

  RequestChoices copyWith({
    String? Function()? insteadOf,
  }) {
    return RequestChoices(
      insteadOf: insteadOf == null ? this.insteadOf : insteadOf(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(60);
    TraitHelpers.serializeOptionStr(insteadOf, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestChoices
      && insteadOf == other.insteadOf;
  }

  @override
  int get hashCode => insteadOf.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'insteadOf: $insteadOf'
        ')';
      return true;
    }());

    return fullString ?? 'RequestChoices';
  }
}

@immutable
class RequestSetLogging extends Request {
  const RequestSetLogging({
    required this.mode,
  }) : super();

  static RequestSetLogging load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetLogging(
      mode: LoggingMode.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final LoggingMode mode;

  RequestSetLogging copyWith({
    LoggingMode? mode,
  }) {
    return RequestSetLogging(
      mode: mode ?? this.mode,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(61);
    mode.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetLogging
      && mode == other.mode;
  }

  @override
  int get hashCode => mode.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'mode: $mode'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetLogging';
  }
}

@immutable
class RequestSetRestSignal extends Request {
  const RequestSetRestSignal({
    required this.sound,
    required this.vibration,
  }) : super();

  static RequestSetRestSignal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetRestSignal(
      sound: deserializer.deserializeBool(),
      vibration: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final bool sound;
  final bool vibration;

  RequestSetRestSignal copyWith({
    bool? sound,
    bool? vibration,
  }) {
    return RequestSetRestSignal(
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(62);
    serializer.serializeBool(sound);
    serializer.serializeBool(vibration);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetRestSignal
      && sound == other.sound
      && vibration == other.vibration;
  }

  @override
  int get hashCode => Object.hash(
        sound,
        vibration,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'sound: $sound, '
        'vibration: $vibration'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetRestSignal';
  }
}

@immutable
class RequestSetPalette extends Request {
  const RequestSetPalette({
    required this.id,
  }) : super();

  static RequestSetPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetPalette(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestSetPalette copyWith({
    String? id,
  }) {
    return RequestSetPalette(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(63);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetPalette
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetPalette';
  }
}

@immutable
class RequestSetGlass extends Request {
  const RequestSetGlass({
    required this.opacity,
  }) : super();

  static RequestSetGlass load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetGlass(
      opacity: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double opacity;

  RequestSetGlass copyWith({
    double? opacity,
  }) {
    return RequestSetGlass(
      opacity: opacity ?? this.opacity,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(64);
    serializer.serializeFloat64(opacity);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetGlass
      && opacity == other.opacity;
  }

  @override
  int get hashCode => opacity.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'opacity: $opacity'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetGlass';
  }
}

@immutable
class RequestCheckPalette extends Request {
  const RequestCheckPalette({
    required this.palette,
  }) : super();

  static RequestCheckPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCheckPalette(
      palette: Palette.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Palette palette;

  RequestCheckPalette copyWith({
    Palette? palette,
  }) {
    return RequestCheckPalette(
      palette: palette ?? this.palette,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(65);
    palette.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCheckPalette
      && palette == other.palette;
  }

  @override
  int get hashCode => palette.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'palette: $palette'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCheckPalette';
  }
}

@immutable
class RequestSavePalette extends Request {
  const RequestSavePalette({
    required this.palette,
  }) : super();

  static RequestSavePalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSavePalette(
      palette: Palette.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Palette palette;

  RequestSavePalette copyWith({
    Palette? palette,
  }) {
    return RequestSavePalette(
      palette: palette ?? this.palette,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(66);
    palette.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSavePalette
      && palette == other.palette;
  }

  @override
  int get hashCode => palette.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'palette: $palette'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSavePalette';
  }
}

@immutable
class RequestDeletePalette extends Request {
  const RequestDeletePalette({
    required this.id,
  }) : super();

  static RequestDeletePalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeletePalette(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeletePalette copyWith({
    String? id,
  }) {
    return RequestDeletePalette(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(67);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeletePalette
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeletePalette';
  }
}

@immutable
class RequestGyms extends Request {
  const RequestGyms(
  ) : super();

  static RequestGyms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestGyms(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(68);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestGyms;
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

    return fullString ?? 'RequestGyms';
  }
}

@immutable
class RequestSaveGym extends Request {
  const RequestSaveGym({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveGym(
      id: deserializer.deserializeString(),
      form: GymForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final GymForm form;

  RequestSaveGym copyWith({
    String? id,
    GymForm? form,
  }) {
    return RequestSaveGym(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(69);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveGym
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveGym';
  }
}

@immutable
class RequestUseGym extends Request {
  const RequestUseGym({
    required this.id,
  }) : super();

  static RequestUseGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestUseGym(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestUseGym copyWith({
    String? id,
  }) {
    return RequestUseGym(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(70);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestUseGym
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestUseGym';
  }
}

@immutable
class RequestDeleteGym extends Request {
  const RequestDeleteGym({
    required this.id,
  }) : super();

  static RequestDeleteGym load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteGym(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteGym copyWith({
    String? id,
  }) {
    return RequestDeleteGym(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(71);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteGym
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteGym';
  }
}

@immutable
class RequestGymSample extends Request {
  const RequestGymSample({
    required this.form,
    this.bar,
    required this.wanted,
    required this.pick,
  }) : super();

  static RequestGymSample load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestGymSample(
      form: GymForm.deserialize(deserializer),
      bar: TraitHelpers.deserializeOptionStr(deserializer),
      wanted: Weight.deserialize(deserializer),
      pick: Pick.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final GymForm form;
  final String? bar;
  final Weight wanted;
  final Pick pick;

  RequestGymSample copyWith({
    GymForm? form,
    String? Function()? bar,
    Weight? wanted,
    Pick? pick,
  }) {
    return RequestGymSample(
      form: form ?? this.form,
      bar: bar == null ? this.bar : bar(),
      wanted: wanted ?? this.wanted,
      pick: pick ?? this.pick,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(72);
    form.serialize(serializer);
    TraitHelpers.serializeOptionStr(bar, serializer);
    wanted.serialize(serializer);
    pick.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestGymSample
      && form == other.form
      && bar == other.bar
      && wanted == other.wanted
      && pick == other.pick;
  }

  @override
  int get hashCode => Object.hash(
        form,
        bar,
        wanted,
        pick,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form, '
        'bar: $bar, '
        'wanted: $wanted, '
        'pick: $pick'
        ')';
      return true;
    }());

    return fullString ?? 'RequestGymSample';
  }
}

@immutable
class RequestConvert extends Request {
  const RequestConvert({
    required this.weight,
    required this.to,
  }) : super();

  static RequestConvert load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestConvert(
      weight: Weight.deserialize(deserializer),
      to: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;
  final WeightUnit to;

  RequestConvert copyWith({
    Weight? weight,
    WeightUnit? to,
  }) {
    return RequestConvert(
      weight: weight ?? this.weight,
      to: to ?? this.to,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(73);
    weight.serialize(serializer);
    to.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestConvert
      && weight == other.weight
      && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weight: $weight, '
        'to: $to'
        ')';
      return true;
    }());

    return fullString ?? 'RequestConvert';
  }
}

@immutable
class RequestExerciseUse extends Request {
  const RequestExerciseUse({
    required this.id,
  }) : super();

  static RequestExerciseUse load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExerciseUse(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestExerciseUse copyWith({
    String? id,
  }) {
    return RequestExerciseUse(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(74);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExerciseUse
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExerciseUse';
  }
}

@immutable
class RequestData extends Request {
  const RequestData(
  ) : super();

  static RequestData load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestData(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(75);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestData;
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

    return fullString ?? 'RequestData';
  }
}

@immutable
class RequestBackupContents extends Request {
  const RequestBackupContents({
    required this.name,
  }) : super();

  static RequestBackupContents load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestBackupContents(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  RequestBackupContents copyWith({
    String? name,
  }) {
    return RequestBackupContents(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(76);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestBackupContents
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'RequestBackupContents';
  }
}

@immutable
class RequestExport extends Request {
  const RequestExport({
    required this.format,
    required this.offsetMinutes,
  }) : super();

  static RequestExport load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExport(
      format: ExportFormat.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExportFormat format;
  final int offsetMinutes;

  RequestExport copyWith({
    ExportFormat? format,
    int? offsetMinutes,
  }) {
    return RequestExport(
      format: format ?? this.format,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(77);
    format.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExport
      && format == other.format
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        format,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'format: $format, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExport';
  }
}

@immutable
class RequestDeleteEverything extends Request {
  const RequestDeleteEverything(
  ) : super();

  static RequestDeleteEverything load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteEverything(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(78);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteEverything;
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

    return fullString ?? 'RequestDeleteEverything';
  }
}

@immutable
class RequestSetWarmUps extends Request {
  const RequestSetWarmUps({
    required this.exercise,
    required this.on,
  }) : super();

  static RequestSetWarmUps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetWarmUps(
      exercise: deserializer.deserializeString(),
      on: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final bool on;

  RequestSetWarmUps copyWith({
    String? exercise,
    bool? on,
  }) {
    return RequestSetWarmUps(
      exercise: exercise ?? this.exercise,
      on: on ?? this.on,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(79);
    serializer.serializeString(exercise);
    serializer.serializeBool(on);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetWarmUps
      && exercise == other.exercise
      && on == other.on;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        on,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'on: $on'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetWarmUps';
  }
}

@immutable
class RequestProgress extends Request {
  const RequestProgress({
    required this.offsetMinutes,
  }) : super();

  static RequestProgress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestProgress(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestProgress copyWith({
    int? offsetMinutes,
  }) {
    return RequestProgress(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(80);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestProgress
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestProgress';
  }
}

@immutable
class RequestExerciseProgress extends Request {
  const RequestExerciseProgress({
    required this.exercise,
    required this.offsetMinutes,
  }) : super();

  static RequestExerciseProgress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExerciseProgress(
      exercise: deserializer.deserializeString(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final int offsetMinutes;

  RequestExerciseProgress copyWith({
    String? exercise,
    int? offsetMinutes,
  }) {
    return RequestExerciseProgress(
      exercise: exercise ?? this.exercise,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(81);
    serializer.serializeString(exercise);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExerciseProgress
      && exercise == other.exercise
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExerciseProgress';
  }
}

@immutable
class RequestMilestoneFeed extends Request {
  const RequestMilestoneFeed({
    required this.offsetMinutes,
  }) : super();

  static RequestMilestoneFeed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMilestoneFeed(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestMilestoneFeed copyWith({
    int? offsetMinutes,
  }) {
    return RequestMilestoneFeed(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(82);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMilestoneFeed
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestMilestoneFeed';
  }
}

@immutable
class RequestMilestonesSeen extends Request {
  const RequestMilestonesSeen({
    required this.offsetMinutes,
  }) : super();

  static RequestMilestonesSeen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMilestonesSeen(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestMilestonesSeen copyWith({
    int? offsetMinutes,
  }) {
    return RequestMilestonesSeen(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(83);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMilestonesSeen
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestMilestonesSeen';
  }
}

@immutable
class RequestVolume extends Request {
  const RequestVolume({
    required this.by,
    required this.offsetMinutes,
  }) : super();

  static RequestVolume load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestVolume(
      by: VolumeBy.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final VolumeBy by;
  final int offsetMinutes;

  RequestVolume copyWith({
    VolumeBy? by,
    int? offsetMinutes,
  }) {
    return RequestVolume(
      by: by ?? this.by,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(84);
    by.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestVolume
      && by == other.by
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        by,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'by: $by, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestVolume';
  }
}

@immutable
class RequestMuscleLoad extends Request {
  const RequestMuscleLoad({
    required this.days,
    required this.offsetMinutes,
  }) : super();

  static RequestMuscleLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMuscleLoad(
      days: deserializer.deserializeUint32(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int days;
  final int offsetMinutes;

  RequestMuscleLoad copyWith({
    int? days,
    int? offsetMinutes,
  }) {
    return RequestMuscleLoad(
      days: days ?? this.days,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(85);
    serializer.serializeUint32(days);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMuscleLoad
      && days == other.days
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        days,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'days: $days, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestMuscleLoad';
  }
}

@immutable
class RequestWorkSets extends Request {
  const RequestWorkSets({
    required this.exercise,
    required this.workouts,
  }) : super();

  static RequestWorkSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestWorkSets(
      exercise: deserializer.deserializeString(),
      workouts: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String exercise;
  final List<String> workouts;

  RequestWorkSets copyWith({
    String? exercise,
    List<String>? workouts,
  }) {
    return RequestWorkSets(
      exercise: exercise ?? this.exercise,
      workouts: workouts ?? this.workouts,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(86);
    serializer.serializeString(exercise);
    TraitHelpers.serializeVectorStr(workouts, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestWorkSets
      && exercise == other.exercise
      && listEquals(workouts, other.workouts);
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        workouts,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'workouts: $workouts'
        ')';
      return true;
    }());

    return fullString ?? 'RequestWorkSets';
  }
}

@immutable
class RequestTrainingDays extends Request {
  const RequestTrainingDays({
    required this.offsetMinutes,
  }) : super();

  static RequestTrainingDays load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestTrainingDays(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestTrainingDays copyWith({
    int? offsetMinutes,
  }) {
    return RequestTrainingDays(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(87);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestTrainingDays
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestTrainingDays';
  }
}

@immutable
class RequestWorkoutsBetween extends Request {
  const RequestWorkoutsBetween({
    required this.first,
    required this.last,
    required this.offsetMinutes,
  }) : super();

  static RequestWorkoutsBetween load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestWorkoutsBetween(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date first;
  final Date last;
  final int offsetMinutes;

  RequestWorkoutsBetween copyWith({
    Date? first,
    Date? last,
    int? offsetMinutes,
  }) {
    return RequestWorkoutsBetween(
      first: first ?? this.first,
      last: last ?? this.last,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(88);
    first.serialize(serializer);
    last.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestWorkoutsBetween
      && first == other.first
      && last == other.last
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'first: $first, '
        'last: $last, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestWorkoutsBetween';
  }
}

@immutable
class RequestPreviewHistory extends Request {
  const RequestPreviewHistory({
    required this.tables,
    required this.offsetMinutes,
  }) : super();

  static RequestPreviewHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPreviewHistory(
      tables: TraitHelpers.deserializeVectorHistoryTable(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<HistoryTable> tables;
  final int offsetMinutes;

  RequestPreviewHistory copyWith({
    List<HistoryTable>? tables,
    int? offsetMinutes,
  }) {
    return RequestPreviewHistory(
      tables: tables ?? this.tables,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(89);
    TraitHelpers.serializeVectorHistoryTable(tables, serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPreviewHistory
      && listEquals(tables, other.tables)
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        tables,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'tables: $tables, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPreviewHistory';
  }
}

@immutable
class RequestImportHistory extends Request {
  const RequestImportHistory({
    required this.tables,
    required this.offsetMinutes,
  }) : super();

  static RequestImportHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportHistory(
      tables: TraitHelpers.deserializeVectorHistoryTable(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<HistoryTable> tables;
  final int offsetMinutes;

  RequestImportHistory copyWith({
    List<HistoryTable>? tables,
    int? offsetMinutes,
  }) {
    return RequestImportHistory(
      tables: tables ?? this.tables,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(90);
    TraitHelpers.serializeVectorHistoryTable(tables, serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportHistory
      && listEquals(tables, other.tables)
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        tables,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'tables: $tables, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportHistory';
  }
}

@immutable
class RequestYearPlan extends Request {
  const RequestYearPlan({
    required this.offsetMinutes,
  }) : super();

  static RequestYearPlan load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestYearPlan(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestYearPlan copyWith({
    int? offsetMinutes,
  }) {
    return RequestYearPlan(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(91);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestYearPlan
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestYearPlan';
  }
}

@immutable
class RequestPreviewYear extends Request {
  const RequestPreviewYear({
    required this.change,
    required this.offsetMinutes,
  }) : super();

  static RequestPreviewYear load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPreviewYear(
      change: YearChange.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final YearChange change;
  final int offsetMinutes;

  RequestPreviewYear copyWith({
    YearChange? change,
    int? offsetMinutes,
  }) {
    return RequestPreviewYear(
      change: change ?? this.change,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(92);
    change.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPreviewYear
      && change == other.change
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        change,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'change: $change, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPreviewYear';
  }
}

@immutable
class RequestChangeYear extends Request {
  const RequestChangeYear({
    required this.change,
    required this.offsetMinutes,
  }) : super();

  static RequestChangeYear load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestChangeYear(
      change: YearChange.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final YearChange change;
  final int offsetMinutes;

  RequestChangeYear copyWith({
    YearChange? change,
    int? offsetMinutes,
  }) {
    return RequestChangeYear(
      change: change ?? this.change,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(93);
    change.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestChangeYear
      && change == other.change
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        change,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'change: $change, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestChangeYear';
  }
}

@immutable
class RequestReviewPeriod extends Request {
  const RequestReviewPeriod({
    required this.first,
    required this.last,
    this.only,
    required this.offsetMinutes,
  }) : super();

  static RequestReviewPeriod load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReviewPeriod(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      only: TraitHelpers.deserializeOptionReviewedOnly(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date first;
  final Date last;
  final ReviewedOnly? only;
  final int offsetMinutes;

  RequestReviewPeriod copyWith({
    Date? first,
    Date? last,
    ReviewedOnly? Function()? only,
    int? offsetMinutes,
  }) {
    return RequestReviewPeriod(
      first: first ?? this.first,
      last: last ?? this.last,
      only: only == null ? this.only : only(),
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(94);
    first.serialize(serializer);
    last.serialize(serializer);
    TraitHelpers.serializeOptionReviewedOnly(only, serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReviewPeriod
      && first == other.first
      && last == other.last
      && only == other.only
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        only,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'first: $first, '
        'last: $last, '
        'only: $only, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReviewPeriod';
  }
}

@immutable
class RequestRelativeIntensity extends Request {
  const RequestRelativeIntensity({
    required this.first,
    required this.last,
    required this.only,
    required this.max,
    required this.atLeast,
    required this.offsetMinutes,
  }) : super();

  static RequestRelativeIntensity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRelativeIntensity(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      only: ReviewedOnly.deserialize(deserializer),
      max: Weight.deserialize(deserializer),
      atLeast: deserializer.deserializeFloat64(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date first;
  final Date last;
  final ReviewedOnly only;
  final Weight max;
  final double atLeast;
  final int offsetMinutes;

  RequestRelativeIntensity copyWith({
    Date? first,
    Date? last,
    ReviewedOnly? only,
    Weight? max,
    double? atLeast,
    int? offsetMinutes,
  }) {
    return RequestRelativeIntensity(
      first: first ?? this.first,
      last: last ?? this.last,
      only: only ?? this.only,
      max: max ?? this.max,
      atLeast: atLeast ?? this.atLeast,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(95);
    first.serialize(serializer);
    last.serialize(serializer);
    only.serialize(serializer);
    max.serialize(serializer);
    serializer.serializeFloat64(atLeast);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRelativeIntensity
      && first == other.first
      && last == other.last
      && only == other.only
      && max == other.max
      && atLeast == other.atLeast
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        only,
        max,
        atLeast,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'first: $first, '
        'last: $last, '
        'only: $only, '
        'max: $max, '
        'atLeast: $atLeast, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRelativeIntensity';
  }
}

@immutable
class RequestReviewQueue extends Request {
  const RequestReviewQueue({
    required this.show,
  }) : super();

  static RequestReviewQueue load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReviewQueue(
      show: QueueFilter.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final QueueFilter show;

  RequestReviewQueue copyWith({
    QueueFilter? show,
  }) {
    return RequestReviewQueue(
      show: show ?? this.show,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(96);
    show.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReviewQueue
      && show == other.show;
  }

  @override
  int get hashCode => show.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'show: $show'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReviewQueue';
  }
}

@immutable
class RequestMarkReviewed extends Request {
  const RequestMarkReviewed({
    this.keys,
    required this.show,
  }) : super();

  static RequestMarkReviewed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestMarkReviewed(
      keys: TraitHelpers.deserializeOptionVectorStr(deserializer),
      show: QueueFilter.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<String>? keys;
  final QueueFilter show;

  RequestMarkReviewed copyWith({
    List<String>? Function()? keys,
    QueueFilter? show,
  }) {
    return RequestMarkReviewed(
      keys: keys == null ? this.keys : keys(),
      show: show ?? this.show,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(97);
    TraitHelpers.serializeOptionVectorStr(keys, serializer);
    show.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestMarkReviewed
      && listEquals(keys, other.keys)
      && show == other.show;
  }

  @override
  int get hashCode => Object.hash(
        keys,
        show,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'keys: $keys, '
        'show: $show'
        ')';
      return true;
    }());

    return fullString ?? 'RequestMarkReviewed';
  }
}

@immutable
class RequestFileContents extends Request {
  const RequestFileContents({
    required this.text,
  }) : super();

  static RequestFileContents load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFileContents(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  RequestFileContents copyWith({
    String? text,
  }) {
    return RequestFileContents(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(98);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFileContents
      && text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFileContents';
  }
}

@immutable
class RequestTakeFile extends Request {
  const RequestTakeFile({
    required this.text,
    required this.how,
  }) : super();

  static RequestTakeFile load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestTakeFile(
      text: deserializer.deserializeString(),
      how: TakeHow.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;
  final TakeHow how;

  RequestTakeFile copyWith({
    String? text,
    TakeHow? how,
  }) {
    return RequestTakeFile(
      text: text ?? this.text,
      how: how ?? this.how,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(99);
    serializer.serializeString(text);
    how.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestTakeFile
      && text == other.text
      && how == other.how;
  }

  @override
  int get hashCode => Object.hash(
        text,
        how,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text, '
        'how: $how'
        ')';
      return true;
    }());

    return fullString ?? 'RequestTakeFile';
  }
}

@immutable
class RequestBody extends Request {
  const RequestBody({
    required this.offsetMinutes,
    this.days,
  }) : super();

  static RequestBody load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestBody(
      offsetMinutes: deserializer.deserializeInt32(),
      days: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;
  final int? days;

  RequestBody copyWith({
    int? offsetMinutes,
    int? Function()? days,
  }) {
    return RequestBody(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      days: days == null ? this.days : days(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(100);
    serializer.serializeInt32(offsetMinutes);
    TraitHelpers.serializeOptionU32(days, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestBody
      && offsetMinutes == other.offsetMinutes
      && days == other.days;
  }

  @override
  int get hashCode => Object.hash(
        offsetMinutes,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes, '
        'days: $days'
        ')';
      return true;
    }());

    return fullString ?? 'RequestBody';
  }
}

@immutable
class RequestSetBodyUnit extends Request {
  const RequestSetBodyUnit({
    required this.unit,
  }) : super();

  static RequestSetBodyUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetBodyUnit(
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WeightUnit unit;

  RequestSetBodyUnit copyWith({
    WeightUnit? unit,
  }) {
    return RequestSetBodyUnit(
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(101);
    unit.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetBodyUnit
      && unit == other.unit;
  }

  @override
  int get hashCode => unit.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetBodyUnit';
  }
}

@immutable
class RequestSaveMeasurement extends Request {
  const RequestSaveMeasurement({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveMeasurement(
      id: deserializer.deserializeString(),
      form: MeasurementForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final MeasurementForm form;

  RequestSaveMeasurement copyWith({
    String? id,
    MeasurementForm? form,
  }) {
    return RequestSaveMeasurement(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(102);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveMeasurement
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveMeasurement';
  }
}

@immutable
class RequestDeleteMeasurement extends Request {
  const RequestDeleteMeasurement({
    required this.id,
    required this.deleted,
  }) : super();

  static RequestDeleteMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteMeasurement(
      id: deserializer.deserializeString(),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool deleted;

  RequestDeleteMeasurement copyWith({
    String? id,
    bool? deleted,
  }) {
    return RequestDeleteMeasurement(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(103);
    serializer.serializeString(id);
    serializer.serializeBool(deleted);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteMeasurement
      && id == other.id
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteMeasurement';
  }
}

@immutable
class RequestPhotos extends Request {
  const RequestPhotos(
  ) : super();

  static RequestPhotos load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPhotos(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(104);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPhotos;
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

    return fullString ?? 'RequestPhotos';
  }
}

@immutable
class RequestSavePhoto extends Request {
  const RequestSavePhoto({
    required this.photo,
  }) : super();

  static RequestSavePhoto load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSavePhoto(
      photo: PhotoCard.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PhotoCard photo;

  RequestSavePhoto copyWith({
    PhotoCard? photo,
  }) {
    return RequestSavePhoto(
      photo: photo ?? this.photo,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(105);
    photo.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSavePhoto
      && photo == other.photo;
  }

  @override
  int get hashCode => photo.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'photo: $photo'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSavePhoto';
  }
}

@immutable
class RequestDeletePhoto extends Request {
  const RequestDeletePhoto({
    required this.id,
  }) : super();

  static RequestDeletePhoto load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeletePhoto(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeletePhoto copyWith({
    String? id,
  }) {
    return RequestDeletePhoto(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(106);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeletePhoto
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeletePhoto';
  }
}

@immutable
class RequestCardio extends Request {
  const RequestCardio({
    required this.offsetMinutes,
  }) : super();

  static RequestCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardio(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestCardio copyWith({
    int? offsetMinutes,
  }) {
    return RequestCardio(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(107);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardio
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardio';
  }
}

@immutable
class RequestCardioActivities extends Request {
  const RequestCardioActivities(
  ) : super();

  static RequestCardioActivities load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioActivities(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(108);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioActivities;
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

    return fullString ?? 'RequestCardioActivities';
  }
}

@immutable
class RequestSaveCardioActivity extends Request {
  const RequestSaveCardioActivity({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveCardioActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveCardioActivity(
      id: deserializer.deserializeString(),
      form: CardioActivityForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final CardioActivityForm form;

  RequestSaveCardioActivity copyWith({
    String? id,
    CardioActivityForm? form,
  }) {
    return RequestSaveCardioActivity(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(109);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveCardioActivity
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveCardioActivity';
  }
}

@immutable
class RequestDeleteCardioActivity extends Request {
  const RequestDeleteCardioActivity({
    required this.id,
    required this.deleted,
  }) : super();

  static RequestDeleteCardioActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteCardioActivity(
      id: deserializer.deserializeString(),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool deleted;

  RequestDeleteCardioActivity copyWith({
    String? id,
    bool? deleted,
  }) {
    return RequestDeleteCardioActivity(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(110);
    serializer.serializeString(id);
    serializer.serializeBool(deleted);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteCardioActivity
      && id == other.id
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteCardioActivity';
  }
}

@immutable
class RequestCardioRecords extends Request {
  const RequestCardioRecords({
    this.before,
    required this.limit,
  }) : super();

  static RequestCardioRecords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioRecords(
      before: TraitHelpers.deserializeOptionF64(deserializer),
      limit: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double? before;
  final int limit;

  RequestCardioRecords copyWith({
    double? Function()? before,
    int? limit,
  }) {
    return RequestCardioRecords(
      before: before == null ? this.before : before(),
      limit: limit ?? this.limit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(111);
    TraitHelpers.serializeOptionF64(before, serializer);
    serializer.serializeUint32(limit);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioRecords
      && before == other.before
      && limit == other.limit;
  }

  @override
  int get hashCode => Object.hash(
        before,
        limit,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'before: $before, '
        'limit: $limit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardioRecords';
  }
}

@immutable
class RequestCardioRecord extends Request {
  const RequestCardioRecord({
    required this.id,
  }) : super();

  static RequestCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioRecord(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestCardioRecord copyWith({
    String? id,
  }) {
    return RequestCardioRecord(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(112);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioRecord
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardioRecord';
  }
}

@immutable
class RequestSaveCardioRecord extends Request {
  const RequestSaveCardioRecord({
    required this.id,
    required this.form,
  }) : super();

  static RequestSaveCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveCardioRecord(
      id: deserializer.deserializeString(),
      form: CardioForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final CardioForm form;

  RequestSaveCardioRecord copyWith({
    String? id,
    CardioForm? form,
  }) {
    return RequestSaveCardioRecord(
      id: id ?? this.id,
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(113);
    serializer.serializeString(id);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveCardioRecord
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveCardioRecord';
  }
}

@immutable
class RequestDeleteCardioRecord extends Request {
  const RequestDeleteCardioRecord({
    required this.id,
    required this.deleted,
  }) : super();

  static RequestDeleteCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteCardioRecord(
      id: deserializer.deserializeString(),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool deleted;

  RequestDeleteCardioRecord copyWith({
    String? id,
    bool? deleted,
  }) {
    return RequestDeleteCardioRecord(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(114);
    serializer.serializeString(id);
    serializer.serializeBool(deleted);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteCardioRecord
      && id == other.id
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteCardioRecord';
  }
}

@immutable
class RequestStartRecording extends Request {
  const RequestStartRecording({
    required this.id,
    required this.activity,
    required this.at,
    required this.ticks,
    required this.autoPause,
  }) : super();

  static RequestStartRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartRecording(
      id: deserializer.deserializeString(),
      activity: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      ticks: deserializer.deserializeFloat64(),
      autoPause: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String activity;
  final double at;
  final double ticks;
  final bool autoPause;

  RequestStartRecording copyWith({
    String? id,
    String? activity,
    double? at,
    double? ticks,
    bool? autoPause,
  }) {
    return RequestStartRecording(
      id: id ?? this.id,
      activity: activity ?? this.activity,
      at: at ?? this.at,
      ticks: ticks ?? this.ticks,
      autoPause: autoPause ?? this.autoPause,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(115);
    serializer.serializeString(id);
    serializer.serializeString(activity);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(ticks);
    serializer.serializeBool(autoPause);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartRecording
      && id == other.id
      && activity == other.activity
      && at == other.at
      && ticks == other.ticks
      && autoPause == other.autoPause;
  }

  @override
  int get hashCode => Object.hash(
        id,
        activity,
        at,
        ticks,
        autoPause,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'activity: $activity, '
        'at: $at, '
        'ticks: $ticks, '
        'autoPause: $autoPause'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartRecording';
  }
}

@immutable
class RequestRecord extends Request {
  const RequestRecord({
    required this.id,
    required this.at,
    required this.ticks,
    required this.events,
    required this.save,
  }) : super();

  static RequestRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRecord(
      id: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      ticks: deserializer.deserializeFloat64(),
      events: TraitHelpers.deserializeVectorRecordingEvent(deserializer),
      save: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final double at;
  final double ticks;
  final List<RecordingEvent> events;
  final bool save;

  RequestRecord copyWith({
    String? id,
    double? at,
    double? ticks,
    List<RecordingEvent>? events,
    bool? save,
  }) {
    return RequestRecord(
      id: id ?? this.id,
      at: at ?? this.at,
      ticks: ticks ?? this.ticks,
      events: events ?? this.events,
      save: save ?? this.save,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(116);
    serializer.serializeString(id);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(ticks);
    TraitHelpers.serializeVectorRecordingEvent(events, serializer);
    serializer.serializeBool(save);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRecord
      && id == other.id
      && at == other.at
      && ticks == other.ticks
      && listEquals(events, other.events)
      && save == other.save;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        ticks,
        events,
        save,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'ticks: $ticks, '
        'events: $events, '
        'save: $save'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRecord';
  }
}

@immutable
class RequestRecording extends Request {
  const RequestRecording({
    required this.id,
  }) : super();

  static RequestRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRecording(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestRecording copyWith({
    String? id,
  }) {
    return RequestRecording(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(117);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRecording
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRecording';
  }
}

@immutable
class RequestDiscardRecording extends Request {
  const RequestDiscardRecording({
    required this.id,
  }) : super();

  static RequestDiscardRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDiscardRecording(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDiscardRecording copyWith({
    String? id,
  }) {
    return RequestDiscardRecording(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(118);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDiscardRecording
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDiscardRecording';
  }
}

@immutable
class RequestSaveRecording extends Request {
  const RequestSaveRecording({
    required this.id,
    this.form,
  }) : super();

  static RequestSaveRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveRecording(
      id: deserializer.deserializeString(),
      form: TraitHelpers.deserializeOptionCardioForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final CardioForm? form;

  RequestSaveRecording copyWith({
    String? id,
    CardioForm? Function()? form,
  }) {
    return RequestSaveRecording(
      id: id ?? this.id,
      form: form == null ? this.form : form(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(119);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionCardioForm(form, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveRecording
      && id == other.id
      && form == other.form;
  }

  @override
  int get hashCode => Object.hash(
        id,
        form,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveRecording';
  }
}

@immutable
class RequestRoute extends Request {
  const RequestRoute({
    required this.id,
  }) : super();

  static RequestRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRoute(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestRoute copyWith({
    String? id,
  }) {
    return RequestRoute(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(120);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRoute
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRoute';
  }
}

@immutable
class RequestRouteMap extends Request {
  const RequestRouteMap({
    required this.id,
    this.zoom,
  }) : super();

  static RequestRouteMap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRouteMap(
      id: deserializer.deserializeString(),
      zoom: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int? zoom;

  RequestRouteMap copyWith({
    String? id,
    int? Function()? zoom,
  }) {
    return RequestRouteMap(
      id: id ?? this.id,
      zoom: zoom == null ? this.zoom : zoom(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(121);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionU32(zoom, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRouteMap
      && id == other.id
      && zoom == other.zoom;
  }

  @override
  int get hashCode => Object.hash(
        id,
        zoom,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'zoom: $zoom'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRouteMap';
  }
}

@immutable
class RequestExportRoute extends Request {
  const RequestExportRoute({
    required this.id,
  }) : super();

  static RequestExportRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestExportRoute(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestExportRoute copyWith({
    String? id,
  }) {
    return RequestExportRoute(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(122);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestExportRoute
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestExportRoute';
  }
}

@immutable
class RequestDeleteRoute extends Request {
  const RequestDeleteRoute({
    required this.id,
  }) : super();

  static RequestDeleteRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteRoute(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteRoute copyWith({
    String? id,
  }) {
    return RequestDeleteRoute(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(123);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteRoute
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteRoute';
  }
}

@immutable
class RequestRoutes extends Request {
  const RequestRoutes(
  ) : super();

  static RequestRoutes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRoutes(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(124);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRoutes;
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

    return fullString ?? 'RequestRoutes';
  }
}

@immutable
class RequestImportFile extends Request {
  const RequestImportFile({
    required this.id,
    required this.name,
    required this.part,
    required this.parts,
    required this.data,
    required this.offsetMinutes,
  }) : super();

  static RequestImportFile load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportFile(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      part: deserializer.deserializeUint32(),
      parts: deserializer.deserializeUint32(),
      data: deserializer.deserializeString(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String name;
  final int part;
  final int parts;
  final String data;
  final int offsetMinutes;

  RequestImportFile copyWith({
    String? id,
    String? name,
    int? part,
    int? parts,
    String? data,
    int? offsetMinutes,
  }) {
    return RequestImportFile(
      id: id ?? this.id,
      name: name ?? this.name,
      part: part ?? this.part,
      parts: parts ?? this.parts,
      data: data ?? this.data,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(125);
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeUint32(part);
    serializer.serializeUint32(parts);
    serializer.serializeString(data);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportFile
      && id == other.id
      && name == other.name
      && part == other.part
      && parts == other.parts
      && data == other.data
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        part,
        parts,
        data,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name, '
        'part: $part, '
        'parts: $parts, '
        'data: $data, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportFile';
  }
}

@immutable
class RequestImportColumns extends Request {
  const RequestImportColumns({
    required this.file,
    required this.columns,
  }) : super();

  static RequestImportColumns load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportColumns(
      file: deserializer.deserializeString(),
      columns: ImportColumns.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String file;
  final ImportColumns columns;

  RequestImportColumns copyWith({
    String? file,
    ImportColumns? columns,
  }) {
    return RequestImportColumns(
      file: file ?? this.file,
      columns: columns ?? this.columns,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(126);
    serializer.serializeString(file);
    columns.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportColumns
      && file == other.file
      && columns == other.columns;
  }

  @override
  int get hashCode => Object.hash(
        file,
        columns,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'file: $file, '
        'columns: $columns'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportColumns';
  }
}

@immutable
class RequestImportRecords extends Request {
  const RequestImportRecords({
    required this.file,
    required this.records,
  }) : super();

  static RequestImportRecords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestImportRecords(
      file: deserializer.deserializeString(),
      records: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String file;
  final List<String> records;

  RequestImportRecords copyWith({
    String? file,
    List<String>? records,
  }) {
    return RequestImportRecords(
      file: file ?? this.file,
      records: records ?? this.records,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(127);
    serializer.serializeString(file);
    TraitHelpers.serializeVectorStr(records, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestImportRecords
      && file == other.file
      && listEquals(records, other.records);
  }

  @override
  int get hashCode => Object.hash(
        file,
        records,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'file: $file, '
        'records: $records'
        ')';
      return true;
    }());

    return fullString ?? 'RequestImportRecords';
  }
}

@immutable
class RequestFormView extends Request {
  const RequestFormView({
    required this.form,
  }) : super();

  static RequestFormView load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFormView(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestFormView copyWith({
    ProgramForm? form,
  }) {
    return RequestFormView(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(128);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFormView
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFormView';
  }
}

@immutable
class RequestKeepDraft extends Request {
  const RequestKeepDraft({
    required this.form,
  }) : super();

  static RequestKeepDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestKeepDraft(
      form: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm form;

  RequestKeepDraft copyWith({
    ProgramForm? form,
  }) {
    return RequestKeepDraft(
      form: form ?? this.form,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(129);
    form.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestKeepDraft
      && form == other.form;
  }

  @override
  int get hashCode => form.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'form: $form'
        ')';
      return true;
    }());

    return fullString ?? 'RequestKeepDraft';
  }
}

@immutable
class RequestDraft extends Request {
  const RequestDraft({
    this.id,
  }) : super();

  static RequestDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDraft(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestDraft copyWith({
    String? Function()? id,
  }) {
    return RequestDraft(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(130);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDraft
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDraft';
  }
}

@immutable
class RequestDrafts extends Request {
  const RequestDrafts(
  ) : super();

  static RequestDrafts load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDrafts(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(131);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDrafts;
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

    return fullString ?? 'RequestDrafts';
  }
}

@immutable
class RequestDropDraft extends Request {
  const RequestDropDraft({
    this.id,
  }) : super();

  static RequestDropDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDropDraft(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestDropDraft copyWith({
    String? Function()? id,
  }) {
    return RequestDropDraft(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(132);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDropDraft
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDropDraft';
  }
}

@immutable
class RequestPattern extends Request {
  const RequestPattern({
    required this.slot,
    this.track,
  }) : super();

  static RequestPattern load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPattern(
      slot: SlotForm.deserialize(deserializer),
      track: TraitHelpers.deserializeOptionTrackForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final SlotForm slot;
  final TrackForm? track;

  RequestPattern copyWith({
    SlotForm? slot,
    TrackForm? Function()? track,
  }) {
    return RequestPattern(
      slot: slot ?? this.slot,
      track: track == null ? this.track : track(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(133);
    slot.serialize(serializer);
    TraitHelpers.serializeOptionTrackForm(track, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPattern
      && slot == other.slot
      && track == other.track;
  }

  @override
  int get hashCode => Object.hash(
        slot,
        track,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'slot: $slot, '
        'track: $track'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPattern';
  }
}

@immutable
class RequestApplyPattern extends Request {
  const RequestApplyPattern({
    required this.slot,
    this.track,
    required this.pattern,
    required this.newTrack,
  }) : super();

  static RequestApplyPattern load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestApplyPattern(
      slot: SlotForm.deserialize(deserializer),
      track: TraitHelpers.deserializeOptionTrackForm(deserializer),
      pattern: PatternForm.deserialize(deserializer),
      newTrack: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final SlotForm slot;
  final TrackForm? track;
  final PatternForm pattern;
  final String newTrack;

  RequestApplyPattern copyWith({
    SlotForm? slot,
    TrackForm? Function()? track,
    PatternForm? pattern,
    String? newTrack,
  }) {
    return RequestApplyPattern(
      slot: slot ?? this.slot,
      track: track == null ? this.track : track(),
      pattern: pattern ?? this.pattern,
      newTrack: newTrack ?? this.newTrack,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(134);
    slot.serialize(serializer);
    TraitHelpers.serializeOptionTrackForm(track, serializer);
    pattern.serialize(serializer);
    serializer.serializeString(newTrack);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestApplyPattern
      && slot == other.slot
      && track == other.track
      && pattern == other.pattern
      && newTrack == other.newTrack;
  }

  @override
  int get hashCode => Object.hash(
        slot,
        track,
        pattern,
        newTrack,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'slot: $slot, '
        'track: $track, '
        'pattern: $pattern, '
        'newTrack: $newTrack'
        ')';
      return true;
    }());

    return fullString ?? 'RequestApplyPattern';
  }
}

@immutable
class RequestQrCode extends Request {
  const RequestQrCode({
    required this.text,
  }) : super();

  static RequestQrCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestQrCode(
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String text;

  RequestQrCode copyWith({
    String? text,
  }) {
    return RequestQrCode(
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(135);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestQrCode
      && text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestQrCode';
  }
}

@immutable
class RequestFreeSuggestions extends Request {
  const RequestFreeSuggestions({
    required this.exercises,
  }) : super();

  static RequestFreeSuggestions load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFreeSuggestions(
      exercises: TraitHelpers.deserializeVectorExerciseName(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ExerciseName> exercises;

  RequestFreeSuggestions copyWith({
    List<ExerciseName>? exercises,
  }) {
    return RequestFreeSuggestions(
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(136);
    TraitHelpers.serializeVectorExerciseName(exercises, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFreeSuggestions
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => exercises.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFreeSuggestions';
  }
}

@immutable
class RequestStartFree extends Request {
  const RequestStartFree({
    required this.id,
    required this.exercises,
  }) : super();

  static RequestStartFree load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStartFree(
      id: deserializer.deserializeString(),
      exercises: TraitHelpers.deserializeVectorFreeExercise(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final List<FreeExercise> exercises;

  RequestStartFree copyWith({
    String? id,
    List<FreeExercise>? exercises,
  }) {
    return RequestStartFree(
      id: id ?? this.id,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(137);
    serializer.serializeString(id);
    TraitHelpers.serializeVectorFreeExercise(exercises, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStartFree
      && id == other.id
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        id,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStartFree';
  }
}

@immutable
class RequestAgent extends Request {
  const RequestAgent(
  ) : super();

  static RequestAgent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAgent(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(138);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAgent;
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

    return fullString ?? 'RequestAgent';
  }
}

@immutable
class RequestSaveAgentSetup extends Request {
  const RequestSaveAgentSetup({
    required this.baseUrl,
    required this.model,
    required this.contextTokens,
  }) : super();

  static RequestSaveAgentSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveAgentSetup(
      baseUrl: deserializer.deserializeString(),
      model: deserializer.deserializeString(),
      contextTokens: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String baseUrl;
  final String model;
  final int contextTokens;

  RequestSaveAgentSetup copyWith({
    String? baseUrl,
    String? model,
    int? contextTokens,
  }) {
    return RequestSaveAgentSetup(
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      contextTokens: contextTokens ?? this.contextTokens,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(139);
    serializer.serializeString(baseUrl);
    serializer.serializeString(model);
    serializer.serializeUint32(contextTokens);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveAgentSetup
      && baseUrl == other.baseUrl
      && model == other.model
      && contextTokens == other.contextTokens;
  }

  @override
  int get hashCode => Object.hash(
        baseUrl,
        model,
        contextTokens,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'baseUrl: $baseUrl, '
        'model: $model, '
        'contextTokens: $contextTokens'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveAgentSetup';
  }
}

@immutable
class RequestClearAgentSetup extends Request {
  const RequestClearAgentSetup(
  ) : super();

  static RequestClearAgentSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestClearAgentSetup(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(140);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestClearAgentSetup;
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

    return fullString ?? 'RequestClearAgentSetup';
  }
}

@immutable
class RequestTestAgent extends Request {
  const RequestTestAgent(
  ) : super();

  static RequestTestAgent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestTestAgent(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(141);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestTestAgent;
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

    return fullString ?? 'RequestTestAgent';
  }
}

@immutable
class RequestAgentPiece extends Request {
  const RequestAgentPiece({
    required this.call,
    required this.text,
  }) : super();

  static RequestAgentPiece load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAgentPiece(
      call: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String call;
  final String text;

  RequestAgentPiece copyWith({
    String? call,
    String? text,
  }) {
    return RequestAgentPiece(
      call: call ?? this.call,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(142);
    serializer.serializeString(call);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAgentPiece
      && call == other.call
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        call,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'call: $call, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestAgentPiece';
  }
}

@immutable
class RequestAgentEnded extends Request {
  const RequestAgentEnded({
    required this.call,
    required this.end,
  }) : super();

  static RequestAgentEnded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAgentEnded(
      call: deserializer.deserializeString(),
      end: AgentEnd.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String call;
  final AgentEnd end;

  RequestAgentEnded copyWith({
    String? call,
    AgentEnd? end,
  }) {
    return RequestAgentEnded(
      call: call ?? this.call,
      end: end ?? this.end,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(143);
    serializer.serializeString(call);
    end.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAgentEnded
      && call == other.call
      && end == other.end;
  }

  @override
  int get hashCode => Object.hash(
        call,
        end,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'call: $call, '
        'end: $end'
        ')';
      return true;
    }());

    return fullString ?? 'RequestAgentEnded';
  }
}

@immutable
class RequestChats extends Request {
  const RequestChats({
    this.before,
    required this.limit,
  }) : super();

  static RequestChats load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestChats(
      before: TraitHelpers.deserializeOptionF64(deserializer),
      limit: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double? before;
  final int limit;

  RequestChats copyWith({
    double? Function()? before,
    int? limit,
  }) {
    return RequestChats(
      before: before == null ? this.before : before(),
      limit: limit ?? this.limit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(144);
    TraitHelpers.serializeOptionF64(before, serializer);
    serializer.serializeUint32(limit);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestChats
      && before == other.before
      && limit == other.limit;
  }

  @override
  int get hashCode => Object.hash(
        before,
        limit,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'before: $before, '
        'limit: $limit'
        ')';
      return true;
    }());

    return fullString ?? 'RequestChats';
  }
}

@immutable
class RequestChat extends Request {
  const RequestChat({
    required this.id,
    this.before,
  }) : super();

  static RequestChat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestChat(
      id: deserializer.deserializeString(),
      before: TraitHelpers.deserializeOptionU32(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final int? before;

  RequestChat copyWith({
    String? id,
    int? Function()? before,
  }) {
    return RequestChat(
      id: id ?? this.id,
      before: before == null ? this.before : before(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(145);
    serializer.serializeString(id);
    TraitHelpers.serializeOptionU32(before, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestChat
      && id == other.id
      && before == other.before;
  }

  @override
  int get hashCode => Object.hash(
        id,
        before,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'before: $before'
        ')';
      return true;
    }());

    return fullString ?? 'RequestChat';
  }
}

@immutable
class RequestDeleteChat extends Request {
  const RequestDeleteChat({
    required this.id,
  }) : super();

  static RequestDeleteChat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteChat(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteChat copyWith({
    String? id,
  }) {
    return RequestDeleteChat(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(146);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteChat
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteChat';
  }
}

@immutable
class RequestAskAgent extends Request {
  const RequestAskAgent({
    required this.chat,
    required this.id,
    required this.text,
    required this.offsetMinutes,
  }) : super();

  static RequestAskAgent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAskAgent(
      chat: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String chat;
  final String id;
  final String text;
  final int offsetMinutes;

  RequestAskAgent copyWith({
    String? chat,
    String? id,
    String? text,
    int? offsetMinutes,
  }) {
    return RequestAskAgent(
      chat: chat ?? this.chat,
      id: id ?? this.id,
      text: text ?? this.text,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(147);
    serializer.serializeString(chat);
    serializer.serializeString(id);
    serializer.serializeString(text);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAskAgent
      && chat == other.chat
      && id == other.id
      && text == other.text
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        chat,
        id,
        text,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'chat: $chat, '
        'id: $id, '
        'text: $text, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestAskAgent';
  }
}

@immutable
class RequestStopAgent extends Request {
  const RequestStopAgent({
    required this.chat,
  }) : super();

  static RequestStopAgent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestStopAgent(
      chat: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String chat;

  RequestStopAgent copyWith({
    String? chat,
  }) {
    return RequestStopAgent(
      chat: chat ?? this.chat,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(148);
    serializer.serializeString(chat);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestStopAgent
      && chat == other.chat;
  }

  @override
  int get hashCode => chat.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'chat: $chat'
        ')';
      return true;
    }());

    return fullString ?? 'RequestStopAgent';
  }
}

@immutable
class RequestResumeAgent extends Request {
  const RequestResumeAgent({
    required this.chat,
    required this.offsetMinutes,
  }) : super();

  static RequestResumeAgent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestResumeAgent(
      chat: deserializer.deserializeString(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String chat;
  final int offsetMinutes;

  RequestResumeAgent copyWith({
    String? chat,
    int? offsetMinutes,
  }) {
    return RequestResumeAgent(
      chat: chat ?? this.chat,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(149);
    serializer.serializeString(chat);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestResumeAgent
      && chat == other.chat
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        chat,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'chat: $chat, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestResumeAgent';
  }
}

@immutable
class RequestDecideProposal extends Request {
  const RequestDecideProposal({
    required this.id,
    required this.confirm,
    required this.offsetMinutes,
  }) : super();

  static RequestDecideProposal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDecideProposal(
      id: deserializer.deserializeString(),
      confirm: deserializer.deserializeBool(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final bool confirm;
  final int offsetMinutes;

  RequestDecideProposal copyWith({
    String? id,
    bool? confirm,
    int? offsetMinutes,
  }) {
    return RequestDecideProposal(
      id: id ?? this.id,
      confirm: confirm ?? this.confirm,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(150);
    serializer.serializeString(id);
    serializer.serializeBool(confirm);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDecideProposal
      && id == other.id
      && confirm == other.confirm
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        id,
        confirm,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'confirm: $confirm, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDecideProposal';
  }
}

@immutable
class RequestUndoProposal extends Request {
  const RequestUndoProposal({
    required this.id,
  }) : super();

  static RequestUndoProposal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestUndoProposal(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestUndoProposal copyWith({
    String? id,
  }) {
    return RequestUndoProposal(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(151);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestUndoProposal
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestUndoProposal';
  }
}

@immutable
class RequestAgentChanges extends Request {
  const RequestAgentChanges(
  ) : super();

  static RequestAgentChanges load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAgentChanges(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(152);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAgentChanges;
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

    return fullString ?? 'RequestAgentChanges';
  }
}

@immutable
class RequestSetAgentRemembers extends Request {
  const RequestSetAgentRemembers({
    required this.on,
  }) : super();

  static RequestSetAgentRemembers load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetAgentRemembers(
      on: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final bool on;

  RequestSetAgentRemembers copyWith({
    bool? on,
  }) {
    return RequestSetAgentRemembers(
      on: on ?? this.on,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(153);
    serializer.serializeBool(on);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetAgentRemembers
      && on == other.on;
  }

  @override
  int get hashCode => on.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'on: $on'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetAgentRemembers';
  }
}

@immutable
class RequestSaveAgentPreference extends Request {
  const RequestSaveAgentPreference({
    required this.id,
    required this.text,
  }) : super();

  static RequestSaveAgentPreference load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveAgentPreference(
      id: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String text;

  RequestSaveAgentPreference copyWith({
    String? id,
    String? text,
  }) {
    return RequestSaveAgentPreference(
      id: id ?? this.id,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(154);
    serializer.serializeString(id);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveAgentPreference
      && id == other.id
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        id,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveAgentPreference';
  }
}

@immutable
class RequestDeleteAgentPreference extends Request {
  const RequestDeleteAgentPreference({
    this.id,
  }) : super();

  static RequestDeleteAgentPreference load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteAgentPreference(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestDeleteAgentPreference copyWith({
    String? Function()? id,
  }) {
    return RequestDeleteAgentPreference(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(155);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteAgentPreference
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteAgentPreference';
  }
}

@immutable
class RequestAgentDiagnostics extends Request {
  const RequestAgentDiagnostics(
  ) : super();

  static RequestAgentDiagnostics load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAgentDiagnostics(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(156);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAgentDiagnostics;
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

    return fullString ?? 'RequestAgentDiagnostics';
  }
}

@immutable
class RequestAccount extends Request {
  const RequestAccount(
  ) : super();

  static RequestAccount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestAccount(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(157);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestAccount;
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

    return fullString ?? 'RequestAccount';
  }
}

@immutable
class RequestOpenAccount extends Request {
  const RequestOpenAccount({
    required this.account,
    required this.device,
    required this.deviceName,
  }) : super();

  static RequestOpenAccount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestOpenAccount(
      account: AccountOwner.deserialize(deserializer),
      device: deserializer.deserializeString(),
      deviceName: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AccountOwner account;
  final String device;
  final String deviceName;

  RequestOpenAccount copyWith({
    AccountOwner? account,
    String? device,
    String? deviceName,
  }) {
    return RequestOpenAccount(
      account: account ?? this.account,
      device: device ?? this.device,
      deviceName: deviceName ?? this.deviceName,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(158);
    account.serialize(serializer);
    serializer.serializeString(device);
    serializer.serializeString(deviceName);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestOpenAccount
      && account == other.account
      && device == other.device
      && deviceName == other.deviceName;
  }

  @override
  int get hashCode => Object.hash(
        account,
        device,
        deviceName,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'account: $account, '
        'device: $device, '
        'deviceName: $deviceName'
        ')';
      return true;
    }());

    return fullString ?? 'RequestOpenAccount';
  }
}

@immutable
class RequestSwitchAccount extends Request {
  const RequestSwitchAccount({
    required this.account,
    required this.device,
    required this.deviceName,
  }) : super();

  static RequestSwitchAccount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSwitchAccount(
      account: AccountOwner.deserialize(deserializer),
      device: deserializer.deserializeString(),
      deviceName: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AccountOwner account;
  final String device;
  final String deviceName;

  RequestSwitchAccount copyWith({
    AccountOwner? account,
    String? device,
    String? deviceName,
  }) {
    return RequestSwitchAccount(
      account: account ?? this.account,
      device: device ?? this.device,
      deviceName: deviceName ?? this.deviceName,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(159);
    account.serialize(serializer);
    serializer.serializeString(device);
    serializer.serializeString(deviceName);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSwitchAccount
      && account == other.account
      && device == other.device
      && deviceName == other.deviceName;
  }

  @override
  int get hashCode => Object.hash(
        account,
        device,
        deviceName,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'account: $account, '
        'device: $device, '
        'deviceName: $deviceName'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSwitchAccount';
  }
}

@immutable
class RequestLeaveAccount extends Request {
  const RequestLeaveAccount(
  ) : super();

  static RequestLeaveAccount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLeaveAccount(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(160);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLeaveAccount;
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

    return fullString ?? 'RequestLeaveAccount';
  }
}

@immutable
class RequestSyncCall extends Request {
  const RequestSyncCall(
  ) : super();

  static RequestSyncCall load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSyncCall(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(161);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSyncCall;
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

    return fullString ?? 'RequestSyncCall';
  }
}

@immutable
class RequestSyncAnswer extends Request {
  const RequestSyncAnswer({
    required this.status,
    required this.body,
  }) : super();

  static RequestSyncAnswer load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSyncAnswer(
      status: deserializer.deserializeUint32(),
      body: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int status;
  final String body;

  RequestSyncAnswer copyWith({
    int? status,
    String? body,
  }) {
    return RequestSyncAnswer(
      status: status ?? this.status,
      body: body ?? this.body,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(162);
    serializer.serializeUint32(status);
    serializer.serializeString(body);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSyncAnswer
      && status == other.status
      && body == other.body;
  }

  @override
  int get hashCode => Object.hash(
        status,
        body,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'status: $status, '
        'body: $body'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSyncAnswer';
  }
}

@immutable
class RequestConflicts extends Request {
  const RequestConflicts(
  ) : super();

  static RequestConflicts load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestConflicts(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(163);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestConflicts;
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

    return fullString ?? 'RequestConflicts';
  }
}

@immutable
class RequestSettle extends Request {
  const RequestSettle({
    required this.conflict,
    required this.keep,
    required this.both,
    required this.newId,
  }) : super();

  static RequestSettle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSettle(
      conflict: deserializer.deserializeString(),
      keep: deserializer.deserializeString(),
      both: deserializer.deserializeBool(),
      newId: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String conflict;
  final String keep;
  final bool both;
  final String newId;

  RequestSettle copyWith({
    String? conflict,
    String? keep,
    bool? both,
    String? newId,
  }) {
    return RequestSettle(
      conflict: conflict ?? this.conflict,
      keep: keep ?? this.keep,
      both: both ?? this.both,
      newId: newId ?? this.newId,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(164);
    serializer.serializeString(conflict);
    serializer.serializeString(keep);
    serializer.serializeBool(both);
    serializer.serializeString(newId);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSettle
      && conflict == other.conflict
      && keep == other.keep
      && both == other.both
      && newId == other.newId;
  }

  @override
  int get hashCode => Object.hash(
        conflict,
        keep,
        both,
        newId,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'conflict: $conflict, '
        'keep: $keep, '
        'both: $both, '
        'newId: $newId'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSettle';
  }
}

@immutable
class RequestReadPlanTable extends Request {
  const RequestReadPlanTable({
    required this.table,
  }) : super();

  static RequestReadPlanTable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestReadPlanTable(
      table: HistoryTable.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final HistoryTable table;

  RequestReadPlanTable copyWith({
    HistoryTable? table,
  }) {
    return RequestReadPlanTable(
      table: table ?? this.table,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(165);
    table.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestReadPlanTable
      && table == other.table;
  }

  @override
  int get hashCode => table.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'table: $table'
        ')';
      return true;
    }());

    return fullString ?? 'RequestReadPlanTable';
  }
}

@immutable
class RequestProgramPage extends Request {
  const RequestProgramPage({
    required this.id,
  }) : super();

  static RequestProgramPage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestProgramPage(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestProgramPage copyWith({
    String? id,
  }) {
    return RequestProgramPage(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(166);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestProgramPage
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestProgramPage';
  }
}

@immutable
class RequestDayEvent extends Request {
  const RequestDayEvent({
    required this.id,
    required this.at,
    required this.date,
  }) : super();

  static RequestDayEvent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDayEvent(
      id: deserializer.deserializeString(),
      at: DayPlace.deserialize(deserializer),
      date: Date.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final DayPlace at;
  final Date date;

  RequestDayEvent copyWith({
    String? id,
    DayPlace? at,
    Date? date,
  }) {
    return RequestDayEvent(
      id: id ?? this.id,
      at: at ?? this.at,
      date: date ?? this.date,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(167);
    serializer.serializeString(id);
    at.serialize(serializer);
    date.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDayEvent
      && id == other.id
      && at == other.at
      && date == other.date;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        date,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'date: $date'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDayEvent';
  }
}

@immutable
class RequestCheckWeight extends Request {
  const RequestCheckWeight({
    required this.workout,
    required this.set,
    required this.typed,
  }) : super();

  static RequestCheckWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCheckWeight(
      workout: deserializer.deserializeString(),
      set: deserializer.deserializeString(),
      typed: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String set;
  final Weight typed;

  RequestCheckWeight copyWith({
    String? workout,
    String? set,
    Weight? typed,
  }) {
    return RequestCheckWeight(
      workout: workout ?? this.workout,
      set: set ?? this.set,
      typed: typed ?? this.typed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(168);
    serializer.serializeString(workout);
    serializer.serializeString(set);
    typed.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCheckWeight
      && workout == other.workout
      && set == other.set
      && typed == other.typed;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        set,
        typed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'set: $set, '
        'typed: $typed'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCheckWeight';
  }
}

@immutable
class RequestSaveSetup extends Request {
  const RequestSaveSetup({
    required this.workout,
    required this.entry,
    required this.text,
  }) : super();

  static RequestSaveSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveSetup(
      workout: deserializer.deserializeString(),
      entry: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;
  final String entry;
  final String text;

  RequestSaveSetup copyWith({
    String? workout,
    String? entry,
    String? text,
  }) {
    return RequestSaveSetup(
      workout: workout ?? this.workout,
      entry: entry ?? this.entry,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(169);
    serializer.serializeString(workout);
    serializer.serializeString(entry);
    serializer.serializeString(text);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveSetup
      && workout == other.workout
      && entry == other.entry
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        entry,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'entry: $entry, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveSetup';
  }
}

@immutable
class RequestCheckIn extends Request {
  const RequestCheckIn({
    this.day,
    required this.offsetMinutes,
  }) : super();

  static RequestCheckIn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCheckIn(
      day: TraitHelpers.deserializeOptionDate(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date? day;
  final int offsetMinutes;

  RequestCheckIn copyWith({
    Date? Function()? day,
    int? offsetMinutes,
  }) {
    return RequestCheckIn(
      day: day == null ? this.day : day(),
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(170);
    TraitHelpers.serializeOptionDate(day, serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCheckIn
      && day == other.day
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        day,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCheckIn';
  }
}

@immutable
class RequestSaveCheckIn extends Request {
  const RequestSaveCheckIn({
    required this.day,
    required this.form,
    required this.offsetMinutes,
  }) : super();

  static RequestSaveCheckIn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveCheckIn(
      day: Date.deserialize(deserializer),
      form: CheckInForm.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date day;
  final CheckInForm form;
  final int offsetMinutes;

  RequestSaveCheckIn copyWith({
    Date? day,
    CheckInForm? form,
    int? offsetMinutes,
  }) {
    return RequestSaveCheckIn(
      day: day ?? this.day,
      form: form ?? this.form,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(171);
    day.serialize(serializer);
    form.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveCheckIn
      && day == other.day
      && form == other.form
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        day,
        form,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'form: $form, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveCheckIn';
  }
}

@immutable
class RequestPrivateEntry extends Request {
  const RequestPrivateEntry({
    required this.day,
    required this.kind,
  }) : super();

  static RequestPrivateEntry load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestPrivateEntry(
      day: Date.deserialize(deserializer),
      kind: PrivateKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date day;
  final PrivateKind kind;

  RequestPrivateEntry copyWith({
    Date? day,
    PrivateKind? kind,
  }) {
    return RequestPrivateEntry(
      day: day ?? this.day,
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(172);
    day.serialize(serializer);
    kind.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestPrivateEntry
      && day == other.day
      && kind == other.kind;
  }

  @override
  int get hashCode => Object.hash(
        day,
        kind,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'kind: $kind'
        ')';
      return true;
    }());

    return fullString ?? 'RequestPrivateEntry';
  }
}

@immutable
class RequestSavePrivateEntry extends Request {
  const RequestSavePrivateEntry({
    required this.day,
    required this.kind,
    required this.text,
    required this.adult,
    required this.offsetMinutes,
  }) : super();

  static RequestSavePrivateEntry load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSavePrivateEntry(
      day: Date.deserialize(deserializer),
      kind: PrivateKind.deserialize(deserializer),
      text: deserializer.deserializeString(),
      adult: deserializer.deserializeBool(),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date day;
  final PrivateKind kind;
  final String text;
  final bool adult;
  final int offsetMinutes;

  RequestSavePrivateEntry copyWith({
    Date? day,
    PrivateKind? kind,
    String? text,
    bool? adult,
    int? offsetMinutes,
  }) {
    return RequestSavePrivateEntry(
      day: day ?? this.day,
      kind: kind ?? this.kind,
      text: text ?? this.text,
      adult: adult ?? this.adult,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(173);
    day.serialize(serializer);
    kind.serialize(serializer);
    serializer.serializeString(text);
    serializer.serializeBool(adult);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSavePrivateEntry
      && day == other.day
      && kind == other.kind
      && text == other.text
      && adult == other.adult
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        day,
        kind,
        text,
        adult,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'kind: $kind, '
        'text: $text, '
        'adult: $adult, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSavePrivateEntry';
  }
}

@immutable
class RequestClearCheckIn extends Request {
  const RequestClearCheckIn({
    required this.day,
    required this.offsetMinutes,
  }) : super();

  static RequestClearCheckIn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestClearCheckIn(
      day: Date.deserialize(deserializer),
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Date day;
  final int offsetMinutes;

  RequestClearCheckIn copyWith({
    Date? day,
    int? offsetMinutes,
  }) {
    return RequestClearCheckIn(
      day: day ?? this.day,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(174);
    day.serialize(serializer);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestClearCheckIn
      && day == other.day
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        day,
        offsetMinutes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestClearCheckIn';
  }
}

@immutable
class RequestCardioWeeks extends Request {
  const RequestCardioWeeks({
    required this.offsetMinutes,
  }) : super();

  static RequestCardioWeeks load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestCardioWeeks(
      offsetMinutes: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int offsetMinutes;

  RequestCardioWeeks copyWith({
    int? offsetMinutes,
  }) {
    return RequestCardioWeeks(
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(175);
    serializer.serializeInt32(offsetMinutes);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestCardioWeeks
      && offsetMinutes == other.offsetMinutes;
  }

  @override
  int get hashCode => offsetMinutes.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'offsetMinutes: $offsetMinutes'
        ')';
      return true;
    }());

    return fullString ?? 'RequestCardioWeeks';
  }
}

@immutable
class RequestSetClips extends Request {
  const RequestSetClips({
    required this.workout,
  }) : super();

  static RequestSetClips load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSetClips(
      workout: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String workout;

  RequestSetClips copyWith({
    String? workout,
  }) {
    return RequestSetClips(
      workout: workout ?? this.workout,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(176);
    serializer.serializeString(workout);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSetClips
      && workout == other.workout;
  }

  @override
  int get hashCode => workout.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSetClips';
  }
}

@immutable
class RequestSaveSetClip extends Request {
  const RequestSaveSetClip({
    required this.clip,
  }) : super();

  static RequestSaveSetClip load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestSaveSetClip(
      clip: SetClip.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final SetClip clip;

  RequestSaveSetClip copyWith({
    SetClip? clip,
  }) {
    return RequestSaveSetClip(
      clip: clip ?? this.clip,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(177);
    clip.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestSaveSetClip
      && clip == other.clip;
  }

  @override
  int get hashCode => clip.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'clip: $clip'
        ')';
      return true;
    }());

    return fullString ?? 'RequestSaveSetClip';
  }
}

@immutable
class RequestDeleteSetClip extends Request {
  const RequestDeleteSetClip({
    required this.id,
  }) : super();

  static RequestDeleteSetClip load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestDeleteSetClip(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  RequestDeleteSetClip copyWith({
    String? id,
  }) {
    return RequestDeleteSetClip(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(178);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestDeleteSetClip
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestDeleteSetClip';
  }
}

@immutable
class RequestLooseClips extends Request {
  const RequestLooseClips(
  ) : super();

  static RequestLooseClips load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestLooseClips(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(179);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestLooseClips;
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

    return fullString ?? 'RequestLooseClips';
  }
}

@immutable
class RequestClipAngle extends Request {
  const RequestClipAngle({
    required this.aspect,
    required this.points,
  }) : super();

  static RequestClipAngle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestClipAngle(
      aspect: deserializer.deserializeFloat64(),
      points: TraitHelpers.deserializeVectorClipPoint(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double aspect;
  final List<ClipPoint> points;

  RequestClipAngle copyWith({
    double? aspect,
    List<ClipPoint>? points,
  }) {
    return RequestClipAngle(
      aspect: aspect ?? this.aspect,
      points: points ?? this.points,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(180);
    serializer.serializeFloat64(aspect);
    TraitHelpers.serializeVectorClipPoint(points, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestClipAngle
      && aspect == other.aspect
      && listEquals(points, other.points);
  }

  @override
  int get hashCode => Object.hash(
        aspect,
        points,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'aspect: $aspect, '
        'points: $points'
        ')';
      return true;
    }());

    return fullString ?? 'RequestClipAngle';
  }
}

@immutable
class RequestClipHeads extends Request {
  const RequestClipHeads({
    this.id,
  }) : super();

  static RequestClipHeads load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestClipHeads(
      id: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String? id;

  RequestClipHeads copyWith({
    String? Function()? id,
  }) {
    return RequestClipHeads(
      id: id == null ? this.id : id(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(181);
    TraitHelpers.serializeOptionStr(id, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestClipHeads
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestClipHeads';
  }
}

@immutable
class RequestFindClips extends Request {
  const RequestFindClips({
    required this.heads,
    this.into,
    required this.id,
  }) : super();

  static RequestFindClips load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestFindClips(
      heads: TraitHelpers.deserializeVectorStr(deserializer),
      into: TraitHelpers.deserializeOptionClipPlace(deserializer),
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<String> heads;
  final ClipPlace? into;
  final String id;

  RequestFindClips copyWith({
    List<String>? heads,
    ClipPlace? Function()? into,
    String? id,
  }) {
    return RequestFindClips(
      heads: heads ?? this.heads,
      into: into == null ? this.into : into(),
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(182);
    TraitHelpers.serializeVectorStr(heads, serializer);
    TraitHelpers.serializeOptionClipPlace(into, serializer);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestFindClips
      && listEquals(heads, other.heads)
      && into == other.into
      && id == other.id;
  }

  @override
  int get hashCode => Object.hash(
        heads,
        into,
        id,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'heads: $heads, '
        'into: $into, '
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RequestFindClips';
  }
}

@immutable
class RequestRoutesHere extends Request {
  const RequestRoutesHere(
  ) : super();

  static RequestRoutesHere load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRoutesHere(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(183);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRoutesHere;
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

    return fullString ?? 'RequestRoutesHere';
  }
}

@immutable
class RequestRouteToSend extends Request {
  const RequestRouteToSend({
    required this.record,
  }) : super();

  static RequestRouteToSend load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestRouteToSend(
      record: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String record;

  RequestRouteToSend copyWith({
    String? record,
  }) {
    return RequestRouteToSend(
      record: record ?? this.record,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(184);
    serializer.serializeString(record);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestRouteToSend
      && record == other.record;
  }

  @override
  int get hashCode => record.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record'
        ')';
      return true;
    }());

    return fullString ?? 'RequestRouteToSend';
  }
}

@immutable
class RequestTakeRoute extends Request {
  const RequestTakeRoute({
    required this.id,
    required this.manifest,
    required this.parts,
  }) : super();

  static RequestTakeRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RequestTakeRoute(
      id: deserializer.deserializeString(),
      manifest: deserializer.deserializeString(),
      parts: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;
  final String manifest;
  final List<String> parts;

  RequestTakeRoute copyWith({
    String? id,
    String? manifest,
    List<String>? parts,
  }) {
    return RequestTakeRoute(
      id: id ?? this.id,
      manifest: manifest ?? this.manifest,
      parts: parts ?? this.parts,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(185);
    serializer.serializeString(id);
    serializer.serializeString(manifest);
    TraitHelpers.serializeVectorStr(parts, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RequestTakeRoute
      && id == other.id
      && manifest == other.manifest
      && listEquals(parts, other.parts);
  }

  @override
  int get hashCode => Object.hash(
        id,
        manifest,
        parts,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'manifest: $manifest, '
        'parts: $parts'
        ')';
      return true;
    }());

    return fullString ?? 'RequestTakeRoute';
  }
}
