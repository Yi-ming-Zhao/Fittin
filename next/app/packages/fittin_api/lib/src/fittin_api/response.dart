// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Response {
  const Response();

  void serialize(BinarySerializer serializer);

  static Response deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ResponseAbout.load(deserializer);
      case 1: return ResponseSettings.load(deserializer);
      case 2: return ResponseBarLoad.load(deserializer);
      case 3: return ResponseFailed.load(deserializer);
      case 4: return ResponseHome.load(deserializer);
      case 5: return ResponsePrograms.load(deserializer);
      case 6: return ResponseSetup.load(deserializer);
      case 7: return ResponseDay.load(deserializer);
      case 8: return ResponseWorkout.load(deserializer);
      case 9: return ResponseHistory.load(deserializer);
      case 10: return ResponseLoaded.load(deserializer);
      case 11: return ResponseExercises.load(deserializer);
      case 12: return ResponseBackups.load(deserializer);
      case 13: return ResponsePreview.load(deserializer);
      case 14: return ResponseProgram.load(deserializer);
      case 15: return ResponseMonths.load(deserializer);
      case 16: return ResponseStartPreview.load(deserializer);
      case 17: return ResponseExercise.load(deserializer);
      case 18: return ResponseExerciseProblems.load(deserializer);
      case 19: return ResponseMilestones.load(deserializer);
      case 20: return ResponseProgramForm.load(deserializer);
      case 21: return ResponseProgramProblems.load(deserializer);
      case 22: return ResponseSavedProgram.load(deserializer);
      case 23: return ResponseNewerProgram.load(deserializer);
      case 24: return ResponseText.load(deserializer);
      case 25: return ResponseSets.load(deserializer);
      case 26: return ResponseTextProblem.load(deserializer);
      case 27: return ResponseDayForm.load(deserializer);
      case 28: return ResponseProgramCode.load(deserializer);
      case 29: return ResponseCodePreview.load(deserializer);
      case 30: return ResponseCodeProblem.load(deserializer);
      case 31: return ResponseStartReview.load(deserializer);
      case 32: return ResponseWeight.load(deserializer);
      case 33: return ResponseHistoryPreview.load(deserializer);
      case 34: return ResponseYearPlan.load(deserializer);
      case 35: return ResponseYearPreview.load(deserializer);
      case 36: return ResponseYearProblem.load(deserializer);
      case 37: return ResponsePeriodReview.load(deserializer);
      case 38: return ResponseIntensityReview.load(deserializer);
      case 39: return ResponseReviewQueue.load(deserializer);
      case 40: return ResponseChoices.load(deserializer);
      case 41: return ResponsePaletteChecks.load(deserializer);
      case 42: return ResponseGyms.load(deserializer);
      case 43: return ResponseGymProblems.load(deserializer);
      case 44: return ResponseGymSample.load(deserializer);
      case 45: return ResponseConverted.load(deserializer);
      case 46: return ResponseExerciseUse.load(deserializer);
      case 47: return ResponseData.load(deserializer);
      case 48: return ResponseBackupContents.load(deserializer);
      case 49: return ResponseExport.load(deserializer);
      case 50: return ResponseProgress.load(deserializer);
      case 51: return ResponseExerciseProgress.load(deserializer);
      case 52: return ResponseMilestoneFeed.load(deserializer);
      case 53: return ResponseVolume.load(deserializer);
      case 54: return ResponseMuscleLoad.load(deserializer);
      case 55: return ResponseWorkSets.load(deserializer);
      case 56: return ResponseTrainingDays.load(deserializer);
      case 57: return ResponseFileContents.load(deserializer);
      case 58: return ResponseFileProblem.load(deserializer);
      case 59: return ResponseBody.load(deserializer);
      case 60: return ResponseMeasurement.load(deserializer);
      case 61: return ResponseMeasurementProblems.load(deserializer);
      case 62: return ResponsePhotos.load(deserializer);
      case 63: return ResponseCardio.load(deserializer);
      case 64: return ResponseCardioActivities.load(deserializer);
      case 65: return ResponseCardioActivity.load(deserializer);
      case 66: return ResponseCardioActivityProblems.load(deserializer);
      case 67: return ResponseCardioRecords.load(deserializer);
      case 68: return ResponseCardioRecord.load(deserializer);
      case 69: return ResponseCardioProblems.load(deserializer);
      case 70: return ResponseRecording.load(deserializer);
      case 71: return ResponseRoute.load(deserializer);
      case 72: return ResponseRouteMap.load(deserializer);
      case 73: return ResponseRouteFile.load(deserializer);
      case 74: return ResponseRoutes.load(deserializer);
      case 75: return ResponseImportPart.load(deserializer);
      case 76: return ResponseImport.load(deserializer);
      case 77: return ResponseImportProblem.load(deserializer);
      case 78: return ResponseImported.load(deserializer);
      case 79: return ResponseFormView.load(deserializer);
      case 80: return ResponseDraft.load(deserializer);
      case 81: return ResponseDrafts.load(deserializer);
      case 82: return ResponsePattern.load(deserializer);
      case 83: return ResponsePatterned.load(deserializer);
      case 84: return ResponseQrCode.load(deserializer);
      case 85: return ResponseFreeSuggestions.load(deserializer);
      case 86: return ResponseAgent.load(deserializer);
      case 87: return ResponseAgentSetupProblems.load(deserializer);
      case 88: return ResponseAgentTest.load(deserializer);
      case 89: return ResponseChats.load(deserializer);
      case 90: return ResponseChat.load(deserializer);
      case 91: return ResponseChatTurn.load(deserializer);
      case 92: return ResponseAgentProposal.load(deserializer);
      case 93: return ResponseAgentChanges.load(deserializer);
      case 94: return ResponseAccount.load(deserializer);
      case 95: return ResponseOtherAccount.load(deserializer);
      case 96: return ResponseServerCall.load(deserializer);
      case 97: return ResponseSynced.load(deserializer);
      case 98: return ResponseConflicts.load(deserializer);
      case 99: return ResponsePlanTable.load(deserializer);
      case 100: return ResponseWeightCheck.load(deserializer);
      case 101: return ResponseCheckIn.load(deserializer);
      case 102: return ResponseCheckInProblems.load(deserializer);
      case 103: return ResponseCardioWeeks.load(deserializer);
      case 104: return ResponseSetClips.load(deserializer);
      case 105: return ResponseLooseClips.load(deserializer);
      case 106: return ResponseClipAngle.load(deserializer);
      case 107: return ResponseClipHeads.load(deserializer);
      case 108: return ResponseFoundClips.load(deserializer);
      case 109: return ResponseRoutesHere.load(deserializer);
      case 110: return ResponseRouteToSend.load(deserializer);
      case 111: return ResponseRouteTaken.load(deserializer);
      default: throw Exception('Unknown variant index for Response: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Response bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Response.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ResponseAbout extends Response {
  const ResponseAbout({
    required this.value,
  }) : super();

  static ResponseAbout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAbout(
      value: About.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final About value;

  ResponseAbout copyWith({
    About? value,
  }) {
    return ResponseAbout(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAbout
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAbout';
  }
}

@immutable
class ResponseSettings extends Response {
  const ResponseSettings({
    required this.value,
  }) : super();

  static ResponseSettings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSettings(
      value: Settings.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Settings value;

  ResponseSettings copyWith({
    Settings? value,
  }) {
    return ResponseSettings(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSettings
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSettings';
  }
}

@immutable
class ResponseBarLoad extends Response {
  const ResponseBarLoad({
    required this.value,
  }) : super();

  static ResponseBarLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBarLoad(
      value: BarLoad.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final BarLoad value;

  ResponseBarLoad copyWith({
    BarLoad? value,
  }) {
    return ResponseBarLoad(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBarLoad
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBarLoad';
  }
}

@immutable
class ResponseFailed extends Response {
  const ResponseFailed({
    required this.value,
  }) : super();

  static ResponseFailed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFailed(
      value: Failure.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Failure value;

  ResponseFailed copyWith({
    Failure? value,
  }) {
    return ResponseFailed(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFailed
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFailed';
  }
}

@immutable
class ResponseHome extends Response {
  const ResponseHome({
    required this.value,
  }) : super();

  static ResponseHome load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseHome(
      value: Home.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Home value;

  ResponseHome copyWith({
    Home? value,
  }) {
    return ResponseHome(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseHome
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseHome';
  }
}

@immutable
class ResponsePrograms extends Response {
  const ResponsePrograms({
    required this.value,
  }) : super();

  static ResponsePrograms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePrograms(
      value: TraitHelpers.deserializeVectorProgramCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ProgramCard> value;

  ResponsePrograms copyWith({
    List<ProgramCard>? value,
  }) {
    return ResponsePrograms(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    TraitHelpers.serializeVectorProgramCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePrograms
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePrograms';
  }
}

@immutable
class ResponseSetup extends Response {
  const ResponseSetup({
    required this.value,
  }) : super();

  static ResponseSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSetup(
      value: Setup.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Setup value;

  ResponseSetup copyWith({
    Setup? value,
  }) {
    return ResponseSetup(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSetup
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSetup';
  }
}

@immutable
class ResponseDay extends Response {
  const ResponseDay({
    required this.value,
  }) : super();

  static ResponseDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseDay(
      value: PlannedDay.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PlannedDay value;

  ResponseDay copyWith({
    PlannedDay? value,
  }) {
    return ResponseDay(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseDay
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseDay';
  }
}

@immutable
class ResponseWorkout extends Response {
  const ResponseWorkout({
    required this.value,
  }) : super();

  static ResponseWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseWorkout(
      value: WorkoutView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final WorkoutView value;

  ResponseWorkout copyWith({
    WorkoutView? value,
  }) {
    return ResponseWorkout(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseWorkout
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseWorkout';
  }
}

@immutable
class ResponseHistory extends Response {
  const ResponseHistory({
    required this.value,
  }) : super();

  static ResponseHistory load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseHistory(
      value: TraitHelpers.deserializeVectorWorkoutCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<WorkoutCard> value;

  ResponseHistory copyWith({
    List<WorkoutCard>? value,
  }) {
    return ResponseHistory(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    TraitHelpers.serializeVectorWorkoutCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseHistory
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseHistory';
  }
}

@immutable
class ResponseLoaded extends Response {
  const ResponseLoaded({
    required this.value,
  }) : super();

  static ResponseLoaded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseLoaded(
      value: Loaded.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Loaded value;

  ResponseLoaded copyWith({
    Loaded? value,
  }) {
    return ResponseLoaded(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseLoaded
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseLoaded';
  }
}

@immutable
class ResponseExercises extends Response {
  const ResponseExercises({
    required this.value,
  }) : super();

  static ResponseExercises load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExercises(
      value: TraitHelpers.deserializeVectorExerciseCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ExerciseCard> value;

  ResponseExercises copyWith({
    List<ExerciseCard>? value,
  }) {
    return ResponseExercises(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    TraitHelpers.serializeVectorExerciseCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExercises
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExercises';
  }
}

@immutable
class ResponseBackups extends Response {
  const ResponseBackups({
    required this.value,
  }) : super();

  static ResponseBackups load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBackups(
      value: TraitHelpers.deserializeVectorBackupCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<BackupCard> value;

  ResponseBackups copyWith({
    List<BackupCard>? value,
  }) {
    return ResponseBackups(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    TraitHelpers.serializeVectorBackupCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBackups
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBackups';
  }
}

@immutable
class ResponsePreview extends Response {
  const ResponsePreview({
    required this.value,
  }) : super();

  static ResponsePreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePreview(
      value: TraitHelpers.deserializeVectorDifference(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<Difference> value;

  ResponsePreview copyWith({
    List<Difference>? value,
  }) {
    return ResponsePreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    TraitHelpers.serializeVectorDifference(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePreview
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePreview';
  }
}

@immutable
class ResponseProgram extends Response {
  const ResponseProgram({
    required this.value,
  }) : super();

  static ResponseProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseProgram(
      value: ProgramView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramView value;

  ResponseProgram copyWith({
    ProgramView? value,
  }) {
    return ResponseProgram(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseProgram
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseProgram';
  }
}

@immutable
class ResponseMonths extends Response {
  const ResponseMonths({
    required this.value,
  }) : super();

  static ResponseMonths load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMonths(
      value: TraitHelpers.deserializeVectorMonthView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<MonthView> value;

  ResponseMonths copyWith({
    List<MonthView>? value,
  }) {
    return ResponseMonths(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    TraitHelpers.serializeVectorMonthView(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMonths
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMonths';
  }
}

@immutable
class ResponseStartPreview extends Response {
  const ResponseStartPreview({
    required this.value,
  }) : super();

  static ResponseStartPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseStartPreview(
      value: TraitHelpers.deserializeVectorPlannedDay(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<PlannedDay> value;

  ResponseStartPreview copyWith({
    List<PlannedDay>? value,
  }) {
    return ResponseStartPreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    TraitHelpers.serializeVectorPlannedDay(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseStartPreview
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseStartPreview';
  }
}

@immutable
class ResponseExercise extends Response {
  const ResponseExercise({
    required this.value,
  }) : super();

  static ResponseExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExercise(
      value: ExerciseView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExerciseView value;

  ResponseExercise copyWith({
    ExerciseView? value,
  }) {
    return ResponseExercise(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExercise
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExercise';
  }
}

@immutable
class ResponseExerciseProblems extends Response {
  const ResponseExerciseProblems({
    required this.value,
  }) : super();

  static ResponseExerciseProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExerciseProblems(
      value: TraitHelpers.deserializeVectorExerciseProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ExerciseProblem> value;

  ResponseExerciseProblems copyWith({
    List<ExerciseProblem>? value,
  }) {
    return ResponseExerciseProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    TraitHelpers.serializeVectorExerciseProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExerciseProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExerciseProblems';
  }
}

@immutable
class ResponseMilestones extends Response {
  const ResponseMilestones({
    required this.value,
  }) : super();

  static ResponseMilestones load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMilestones(
      value: Milestones.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Milestones value;

  ResponseMilestones copyWith({
    Milestones? value,
  }) {
    return ResponseMilestones(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMilestones
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMilestones';
  }
}

@immutable
class ResponseProgramForm extends Response {
  const ResponseProgramForm({
    required this.value,
  }) : super();

  static ResponseProgramForm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseProgramForm(
      value: ProgramForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramForm value;

  ResponseProgramForm copyWith({
    ProgramForm? value,
  }) {
    return ResponseProgramForm(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseProgramForm
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseProgramForm';
  }
}

@immutable
class ResponseProgramProblems extends Response {
  const ResponseProgramProblems({
    required this.value,
  }) : super();

  static ResponseProgramProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseProgramProblems(
      value: TraitHelpers.deserializeVectorProgramProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ProgramProblem> value;

  ResponseProgramProblems copyWith({
    List<ProgramProblem>? value,
  }) {
    return ResponseProgramProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    TraitHelpers.serializeVectorProgramProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseProgramProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseProgramProblems';
  }
}

@immutable
class ResponseSavedProgram extends Response {
  const ResponseSavedProgram({
    required this.value,
  }) : super();

  static ResponseSavedProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSavedProgram(
      value: SavedProgram.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final SavedProgram value;

  ResponseSavedProgram copyWith({
    SavedProgram? value,
  }) {
    return ResponseSavedProgram(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSavedProgram
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSavedProgram';
  }
}

@immutable
class ResponseNewerProgram extends Response {
  const ResponseNewerProgram({
    required this.version,
  }) : super();

  static ResponseNewerProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseNewerProgram(
      version: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int version;

  ResponseNewerProgram copyWith({
    int? version,
  }) {
    return ResponseNewerProgram(
      version: version ?? this.version,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    serializer.serializeUint32(version);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseNewerProgram
      && version == other.version;
  }

  @override
  int get hashCode => version.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'version: $version'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseNewerProgram';
  }
}

@immutable
class ResponseText extends Response {
  const ResponseText({
    required this.value,
  }) : super();

  static ResponseText load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseText(
      value: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String value;

  ResponseText copyWith({
    String? value,
  }) {
    return ResponseText(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    serializer.serializeString(value);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseText
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseText';
  }
}

@immutable
class ResponseSets extends Response {
  const ResponseSets({
    required this.value,
  }) : super();

  static ResponseSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSets(
      value: TraitHelpers.deserializeVectorGroupForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<GroupForm> value;

  ResponseSets copyWith({
    List<GroupForm>? value,
  }) {
    return ResponseSets(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(25);
    TraitHelpers.serializeVectorGroupForm(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSets
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSets';
  }
}

@immutable
class ResponseTextProblem extends Response {
  const ResponseTextProblem({
    required this.value,
  }) : super();

  static ResponseTextProblem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseTextProblem(
      value: TextProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final TextProblem value;

  ResponseTextProblem copyWith({
    TextProblem? value,
  }) {
    return ResponseTextProblem(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(26);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseTextProblem
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseTextProblem';
  }
}

@immutable
class ResponseDayForm extends Response {
  const ResponseDayForm({
    required this.value,
  }) : super();

  static ResponseDayForm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseDayForm(
      value: DayForm.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final DayForm value;

  ResponseDayForm copyWith({
    DayForm? value,
  }) {
    return ResponseDayForm(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(27);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseDayForm
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseDayForm';
  }
}

@immutable
class ResponseProgramCode extends Response {
  const ResponseProgramCode({
    required this.value,
  }) : super();

  static ResponseProgramCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseProgramCode(
      value: ProgramCode.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramCode value;

  ResponseProgramCode copyWith({
    ProgramCode? value,
  }) {
    return ResponseProgramCode(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(28);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseProgramCode
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseProgramCode';
  }
}

@immutable
class ResponseCodePreview extends Response {
  const ResponseCodePreview({
    required this.value,
  }) : super();

  static ResponseCodePreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCodePreview(
      value: CodePreview.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CodePreview value;

  ResponseCodePreview copyWith({
    CodePreview? value,
  }) {
    return ResponseCodePreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(29);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCodePreview
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCodePreview';
  }
}

@immutable
class ResponseCodeProblem extends Response {
  const ResponseCodeProblem({
    required this.value,
  }) : super();

  static ResponseCodeProblem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCodeProblem(
      value: CodeProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CodeProblem value;

  ResponseCodeProblem copyWith({
    CodeProblem? value,
  }) {
    return ResponseCodeProblem(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(30);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCodeProblem
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCodeProblem';
  }
}

@immutable
class ResponseStartReview extends Response {
  const ResponseStartReview({
    required this.value,
  }) : super();

  static ResponseStartReview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseStartReview(
      value: TraitHelpers.deserializeVectorFirstWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<FirstWeight> value;

  ResponseStartReview copyWith({
    List<FirstWeight>? value,
  }) {
    return ResponseStartReview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(31);
    TraitHelpers.serializeVectorFirstWeight(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseStartReview
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseStartReview';
  }
}

@immutable
class ResponseWeight extends Response {
  const ResponseWeight({
    required this.value,
  }) : super();

  static ResponseWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseWeight(
      value: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight value;

  ResponseWeight copyWith({
    Weight? value,
  }) {
    return ResponseWeight(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(32);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseWeight
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseWeight';
  }
}

@immutable
class ResponseHistoryPreview extends Response {
  const ResponseHistoryPreview({
    required this.value,
  }) : super();

  static ResponseHistoryPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseHistoryPreview(
      value: HistoryPreview.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final HistoryPreview value;

  ResponseHistoryPreview copyWith({
    HistoryPreview? value,
  }) {
    return ResponseHistoryPreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(33);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseHistoryPreview
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseHistoryPreview';
  }
}

@immutable
class ResponseYearPlan extends Response {
  const ResponseYearPlan({
    required this.value,
  }) : super();

  static ResponseYearPlan load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseYearPlan(
      value: YearPlan.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final YearPlan value;

  ResponseYearPlan copyWith({
    YearPlan? value,
  }) {
    return ResponseYearPlan(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(34);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseYearPlan
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseYearPlan';
  }
}

@immutable
class ResponseYearPreview extends Response {
  const ResponseYearPreview({
    required this.value,
  }) : super();

  static ResponseYearPreview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseYearPreview(
      value: YearPreview.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final YearPreview value;

  ResponseYearPreview copyWith({
    YearPreview? value,
  }) {
    return ResponseYearPreview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(35);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseYearPreview
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseYearPreview';
  }
}

@immutable
class ResponseYearProblem extends Response {
  const ResponseYearProblem({
    required this.value,
  }) : super();

  static ResponseYearProblem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseYearProblem(
      value: YearProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final YearProblem value;

  ResponseYearProblem copyWith({
    YearProblem? value,
  }) {
    return ResponseYearProblem(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(36);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseYearProblem
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseYearProblem';
  }
}

@immutable
class ResponsePeriodReview extends Response {
  const ResponsePeriodReview({
    required this.value,
  }) : super();

  static ResponsePeriodReview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePeriodReview(
      value: PeriodReview.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PeriodReview value;

  ResponsePeriodReview copyWith({
    PeriodReview? value,
  }) {
    return ResponsePeriodReview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(37);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePeriodReview
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePeriodReview';
  }
}

@immutable
class ResponseIntensityReview extends Response {
  const ResponseIntensityReview({
    required this.value,
  }) : super();

  static ResponseIntensityReview load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseIntensityReview(
      value: IntensityReview.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final IntensityReview value;

  ResponseIntensityReview copyWith({
    IntensityReview? value,
  }) {
    return ResponseIntensityReview(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(38);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseIntensityReview
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseIntensityReview';
  }
}

@immutable
class ResponseReviewQueue extends Response {
  const ResponseReviewQueue({
    required this.value,
  }) : super();

  static ResponseReviewQueue load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseReviewQueue(
      value: ReviewQueue.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ReviewQueue value;

  ResponseReviewQueue copyWith({
    ReviewQueue? value,
  }) {
    return ResponseReviewQueue(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(39);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseReviewQueue
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseReviewQueue';
  }
}

@immutable
class ResponseChoices extends Response {
  const ResponseChoices({
    required this.value,
  }) : super();

  static ResponseChoices load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseChoices(
      value: TraitHelpers.deserializeVectorChoices(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<Choices> value;

  ResponseChoices copyWith({
    List<Choices>? value,
  }) {
    return ResponseChoices(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(40);
    TraitHelpers.serializeVectorChoices(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseChoices
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseChoices';
  }
}

@immutable
class ResponsePaletteChecks extends Response {
  const ResponsePaletteChecks({
    required this.value,
  }) : super();

  static ResponsePaletteChecks load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePaletteChecks(
      value: TraitHelpers.deserializeVectorPaletteCheck(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<PaletteCheck> value;

  ResponsePaletteChecks copyWith({
    List<PaletteCheck>? value,
  }) {
    return ResponsePaletteChecks(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(41);
    TraitHelpers.serializeVectorPaletteCheck(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePaletteChecks
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePaletteChecks';
  }
}

@immutable
class ResponseGyms extends Response {
  const ResponseGyms({
    required this.value,
  }) : super();

  static ResponseGyms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseGyms(
      value: TraitHelpers.deserializeVectorGymView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<GymView> value;

  ResponseGyms copyWith({
    List<GymView>? value,
  }) {
    return ResponseGyms(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(42);
    TraitHelpers.serializeVectorGymView(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseGyms
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseGyms';
  }
}

@immutable
class ResponseGymProblems extends Response {
  const ResponseGymProblems({
    required this.value,
  }) : super();

  static ResponseGymProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseGymProblems(
      value: TraitHelpers.deserializeVectorGymProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<GymProblem> value;

  ResponseGymProblems copyWith({
    List<GymProblem>? value,
  }) {
    return ResponseGymProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(43);
    TraitHelpers.serializeVectorGymProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseGymProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseGymProblems';
  }
}

@immutable
class ResponseGymSample extends Response {
  const ResponseGymSample({
    required this.value,
  }) : super();

  static ResponseGymSample load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseGymSample(
      value: GymSample.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final GymSample value;

  ResponseGymSample copyWith({
    GymSample? value,
  }) {
    return ResponseGymSample(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(44);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseGymSample
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseGymSample';
  }
}

@immutable
class ResponseConverted extends Response {
  const ResponseConverted({
    required this.value,
  }) : super();

  static ResponseConverted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseConverted(
      value: Converted.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Converted value;

  ResponseConverted copyWith({
    Converted? value,
  }) {
    return ResponseConverted(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(45);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseConverted
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseConverted';
  }
}

@immutable
class ResponseExerciseUse extends Response {
  const ResponseExerciseUse({
    required this.value,
  }) : super();

  static ResponseExerciseUse load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExerciseUse(
      value: ExerciseUse.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExerciseUse value;

  ResponseExerciseUse copyWith({
    ExerciseUse? value,
  }) {
    return ResponseExerciseUse(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(46);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExerciseUse
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExerciseUse';
  }
}

@immutable
class ResponseData extends Response {
  const ResponseData({
    required this.value,
  }) : super();

  static ResponseData load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseData(
      value: DataView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final DataView value;

  ResponseData copyWith({
    DataView? value,
  }) {
    return ResponseData(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(47);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseData
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseData';
  }
}

@immutable
class ResponseBackupContents extends Response {
  const ResponseBackupContents({
    required this.value,
  }) : super();

  static ResponseBackupContents load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBackupContents(
      value: BackupContents.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final BackupContents value;

  ResponseBackupContents copyWith({
    BackupContents? value,
  }) {
    return ResponseBackupContents(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(48);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBackupContents
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBackupContents';
  }
}

@immutable
class ResponseExport extends Response {
  const ResponseExport({
    required this.value,
  }) : super();

  static ResponseExport load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExport(
      value: ExportFile.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExportFile value;

  ResponseExport copyWith({
    ExportFile? value,
  }) {
    return ResponseExport(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(49);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExport
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExport';
  }
}

@immutable
class ResponseProgress extends Response {
  const ResponseProgress({
    required this.value,
  }) : super();

  static ResponseProgress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseProgress(
      value: Progress.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Progress value;

  ResponseProgress copyWith({
    Progress? value,
  }) {
    return ResponseProgress(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(50);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseProgress
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseProgress';
  }
}

@immutable
class ResponseExerciseProgress extends Response {
  const ResponseExerciseProgress({
    required this.value,
  }) : super();

  static ResponseExerciseProgress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseExerciseProgress(
      value: ExerciseProgress.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ExerciseProgress value;

  ResponseExerciseProgress copyWith({
    ExerciseProgress? value,
  }) {
    return ResponseExerciseProgress(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(51);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseExerciseProgress
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseExerciseProgress';
  }
}

@immutable
class ResponseMilestoneFeed extends Response {
  const ResponseMilestoneFeed({
    required this.value,
  }) : super();

  static ResponseMilestoneFeed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMilestoneFeed(
      value: TraitHelpers.deserializeVectorMilestone(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<Milestone> value;

  ResponseMilestoneFeed copyWith({
    List<Milestone>? value,
  }) {
    return ResponseMilestoneFeed(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(52);
    TraitHelpers.serializeVectorMilestone(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMilestoneFeed
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMilestoneFeed';
  }
}

@immutable
class ResponseVolume extends Response {
  const ResponseVolume({
    required this.value,
  }) : super();

  static ResponseVolume load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseVolume(
      value: TraitHelpers.deserializeVectorVolumeWeek(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<VolumeWeek> value;

  ResponseVolume copyWith({
    List<VolumeWeek>? value,
  }) {
    return ResponseVolume(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(53);
    TraitHelpers.serializeVectorVolumeWeek(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseVolume
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseVolume';
  }
}

@immutable
class ResponseMuscleLoad extends Response {
  const ResponseMuscleLoad({
    required this.value,
  }) : super();

  static ResponseMuscleLoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMuscleLoad(
      value: MuscleLoad.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final MuscleLoad value;

  ResponseMuscleLoad copyWith({
    MuscleLoad? value,
  }) {
    return ResponseMuscleLoad(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(54);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMuscleLoad
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMuscleLoad';
  }
}

@immutable
class ResponseWorkSets extends Response {
  const ResponseWorkSets({
    required this.value,
  }) : super();

  static ResponseWorkSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseWorkSets(
      value: TraitHelpers.deserializeVectorExerciseDay(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ExerciseDay> value;

  ResponseWorkSets copyWith({
    List<ExerciseDay>? value,
  }) {
    return ResponseWorkSets(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(55);
    TraitHelpers.serializeVectorExerciseDay(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseWorkSets
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseWorkSets';
  }
}

@immutable
class ResponseTrainingDays extends Response {
  const ResponseTrainingDays({
    required this.value,
  }) : super();

  static ResponseTrainingDays load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseTrainingDays(
      value: TrainingDays.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final TrainingDays value;

  ResponseTrainingDays copyWith({
    TrainingDays? value,
  }) {
    return ResponseTrainingDays(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(56);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseTrainingDays
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseTrainingDays';
  }
}

@immutable
class ResponseFileContents extends Response {
  const ResponseFileContents({
    required this.value,
  }) : super();

  static ResponseFileContents load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFileContents(
      value: FileContents.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final FileContents value;

  ResponseFileContents copyWith({
    FileContents? value,
  }) {
    return ResponseFileContents(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(57);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFileContents
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFileContents';
  }
}

@immutable
class ResponseFileProblem extends Response {
  const ResponseFileProblem({
    required this.value,
  }) : super();

  static ResponseFileProblem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFileProblem(
      value: FileProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final FileProblem value;

  ResponseFileProblem copyWith({
    FileProblem? value,
  }) {
    return ResponseFileProblem(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(58);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFileProblem
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFileProblem';
  }
}

@immutable
class ResponseBody extends Response {
  const ResponseBody({
    required this.value,
  }) : super();

  static ResponseBody load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseBody(
      value: BodyView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final BodyView value;

  ResponseBody copyWith({
    BodyView? value,
  }) {
    return ResponseBody(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(59);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseBody
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseBody';
  }
}

@immutable
class ResponseMeasurement extends Response {
  const ResponseMeasurement({
    required this.value,
  }) : super();

  static ResponseMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMeasurement(
      value: MeasurementView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final MeasurementView value;

  ResponseMeasurement copyWith({
    MeasurementView? value,
  }) {
    return ResponseMeasurement(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(60);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMeasurement
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMeasurement';
  }
}

@immutable
class ResponseMeasurementProblems extends Response {
  const ResponseMeasurementProblems({
    required this.value,
  }) : super();

  static ResponseMeasurementProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseMeasurementProblems(
      value: TraitHelpers.deserializeVectorMeasurementProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<MeasurementProblem> value;

  ResponseMeasurementProblems copyWith({
    List<MeasurementProblem>? value,
  }) {
    return ResponseMeasurementProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(61);
    TraitHelpers.serializeVectorMeasurementProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseMeasurementProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseMeasurementProblems';
  }
}

@immutable
class ResponsePhotos extends Response {
  const ResponsePhotos({
    required this.value,
  }) : super();

  static ResponsePhotos load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePhotos(
      value: TraitHelpers.deserializeVectorPhotoCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<PhotoCard> value;

  ResponsePhotos copyWith({
    List<PhotoCard>? value,
  }) {
    return ResponsePhotos(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(62);
    TraitHelpers.serializeVectorPhotoCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePhotos
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePhotos';
  }
}

@immutable
class ResponseCardio extends Response {
  const ResponseCardio({
    required this.value,
  }) : super();

  static ResponseCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardio(
      value: CardioHub.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioHub value;

  ResponseCardio copyWith({
    CardioHub? value,
  }) {
    return ResponseCardio(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(63);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardio
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardio';
  }
}

@immutable
class ResponseCardioActivities extends Response {
  const ResponseCardioActivities({
    required this.value,
  }) : super();

  static ResponseCardioActivities load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioActivities(
      value: TraitHelpers.deserializeVectorCardioActivityView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioActivityView> value;

  ResponseCardioActivities copyWith({
    List<CardioActivityView>? value,
  }) {
    return ResponseCardioActivities(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(64);
    TraitHelpers.serializeVectorCardioActivityView(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioActivities
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioActivities';
  }
}

@immutable
class ResponseCardioActivity extends Response {
  const ResponseCardioActivity({
    required this.value,
  }) : super();

  static ResponseCardioActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioActivity(
      value: CardioActivityView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioActivityView value;

  ResponseCardioActivity copyWith({
    CardioActivityView? value,
  }) {
    return ResponseCardioActivity(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(65);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioActivity
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioActivity';
  }
}

@immutable
class ResponseCardioActivityProblems extends Response {
  const ResponseCardioActivityProblems({
    required this.value,
  }) : super();

  static ResponseCardioActivityProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioActivityProblems(
      value: TraitHelpers.deserializeVectorCardioActivityProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioActivityProblem> value;

  ResponseCardioActivityProblems copyWith({
    List<CardioActivityProblem>? value,
  }) {
    return ResponseCardioActivityProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(66);
    TraitHelpers.serializeVectorCardioActivityProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioActivityProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioActivityProblems';
  }
}

@immutable
class ResponseCardioRecords extends Response {
  const ResponseCardioRecords({
    required this.value,
  }) : super();

  static ResponseCardioRecords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioRecords(
      value: TraitHelpers.deserializeVectorCardioCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioCard> value;

  ResponseCardioRecords copyWith({
    List<CardioCard>? value,
  }) {
    return ResponseCardioRecords(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(67);
    TraitHelpers.serializeVectorCardioCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioRecords
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioRecords';
  }
}

@immutable
class ResponseCardioRecord extends Response {
  const ResponseCardioRecord({
    required this.value,
  }) : super();

  static ResponseCardioRecord load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioRecord(
      value: CardioRecordView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioRecordView value;

  ResponseCardioRecord copyWith({
    CardioRecordView? value,
  }) {
    return ResponseCardioRecord(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(68);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioRecord
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioRecord';
  }
}

@immutable
class ResponseCardioProblems extends Response {
  const ResponseCardioProblems({
    required this.value,
  }) : super();

  static ResponseCardioProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioProblems(
      value: TraitHelpers.deserializeVectorCardioProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioProblem> value;

  ResponseCardioProblems copyWith({
    List<CardioProblem>? value,
  }) {
    return ResponseCardioProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(69);
    TraitHelpers.serializeVectorCardioProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioProblems';
  }
}

@immutable
class ResponseRecording extends Response {
  const ResponseRecording({
    required this.value,
  }) : super();

  static ResponseRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRecording(
      value: RecordingView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RecordingView value;

  ResponseRecording copyWith({
    RecordingView? value,
  }) {
    return ResponseRecording(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(70);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRecording
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRecording';
  }
}

@immutable
class ResponseRoute extends Response {
  const ResponseRoute({
    required this.value,
  }) : super();

  static ResponseRoute load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRoute(
      value: RouteView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteView value;

  ResponseRoute copyWith({
    RouteView? value,
  }) {
    return ResponseRoute(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(71);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRoute
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRoute';
  }
}

@immutable
class ResponseRouteMap extends Response {
  const ResponseRouteMap({
    required this.value,
  }) : super();

  static ResponseRouteMap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRouteMap(
      value: RouteMapView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteMapView value;

  ResponseRouteMap copyWith({
    RouteMapView? value,
  }) {
    return ResponseRouteMap(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(72);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRouteMap
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRouteMap';
  }
}

@immutable
class ResponseRouteFile extends Response {
  const ResponseRouteFile({
    required this.value,
  }) : super();

  static ResponseRouteFile load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRouteFile(
      value: RouteFile.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteFile value;

  ResponseRouteFile copyWith({
    RouteFile? value,
  }) {
    return ResponseRouteFile(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(73);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRouteFile
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRouteFile';
  }
}

@immutable
class ResponseRoutes extends Response {
  const ResponseRoutes({
    required this.value,
  }) : super();

  static ResponseRoutes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRoutes(
      value: TraitHelpers.deserializeVectorRouteCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<RouteCard> value;

  ResponseRoutes copyWith({
    List<RouteCard>? value,
  }) {
    return ResponseRoutes(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(74);
    TraitHelpers.serializeVectorRouteCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRoutes
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRoutes';
  }
}

@immutable
class ResponseImportPart extends Response {
  const ResponseImportPart({
    required this.part,
  }) : super();

  static ResponseImportPart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImportPart(
      part: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int part;

  ResponseImportPart copyWith({
    int? part,
  }) {
    return ResponseImportPart(
      part: part ?? this.part,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(75);
    serializer.serializeUint32(part);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImportPart
      && part == other.part;
  }

  @override
  int get hashCode => part.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'part: $part'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImportPart';
  }
}

@immutable
class ResponseImport extends Response {
  const ResponseImport({
    required this.value,
  }) : super();

  static ResponseImport load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImport(
      value: ImportView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ImportView value;

  ResponseImport copyWith({
    ImportView? value,
  }) {
    return ResponseImport(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(76);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImport
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImport';
  }
}

@immutable
class ResponseImportProblem extends Response {
  const ResponseImportProblem({
    required this.value,
  }) : super();

  static ResponseImportProblem load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImportProblem(
      value: ImportProblem.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ImportProblem value;

  ResponseImportProblem copyWith({
    ImportProblem? value,
  }) {
    return ResponseImportProblem(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(77);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImportProblem
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImportProblem';
  }
}

@immutable
class ResponseImported extends Response {
  const ResponseImported({
    required this.records,
  }) : super();

  static ResponseImported load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseImported(
      records: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int records;

  ResponseImported copyWith({
    int? records,
  }) {
    return ResponseImported(
      records: records ?? this.records,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(78);
    serializer.serializeUint32(records);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseImported
      && records == other.records;
  }

  @override
  int get hashCode => records.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'records: $records'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseImported';
  }
}

@immutable
class ResponseFormView extends Response {
  const ResponseFormView({
    required this.value,
  }) : super();

  static ResponseFormView load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFormView(
      value: FormView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final FormView value;

  ResponseFormView copyWith({
    FormView? value,
  }) {
    return ResponseFormView(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(79);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFormView
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFormView';
  }
}

@immutable
class ResponseDraft extends Response {
  const ResponseDraft({
    required this.value,
  }) : super();

  static ResponseDraft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseDraft(
      value: Draft.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Draft value;

  ResponseDraft copyWith({
    Draft? value,
  }) {
    return ResponseDraft(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(80);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseDraft
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseDraft';
  }
}

@immutable
class ResponseDrafts extends Response {
  const ResponseDrafts({
    required this.value,
  }) : super();

  static ResponseDrafts load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseDrafts(
      value: TraitHelpers.deserializeVectorDraftCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<DraftCard> value;

  ResponseDrafts copyWith({
    List<DraftCard>? value,
  }) {
    return ResponseDrafts(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(81);
    TraitHelpers.serializeVectorDraftCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseDrafts
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseDrafts';
  }
}

@immutable
class ResponsePattern extends Response {
  const ResponsePattern({
    this.value,
  }) : super();

  static ResponsePattern load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePattern(
      value: TraitHelpers.deserializeOptionPatternForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PatternForm? value;

  ResponsePattern copyWith({
    PatternForm? Function()? value,
  }) {
    return ResponsePattern(
      value: value == null ? this.value : value(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(82);
    TraitHelpers.serializeOptionPatternForm(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePattern
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePattern';
  }
}

@immutable
class ResponsePatterned extends Response {
  const ResponsePatterned({
    required this.value,
  }) : super();

  static ResponsePatterned load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePatterned(
      value: Patterned.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Patterned value;

  ResponsePatterned copyWith({
    Patterned? value,
  }) {
    return ResponsePatterned(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(83);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePatterned
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePatterned';
  }
}

@immutable
class ResponseQrCode extends Response {
  const ResponseQrCode({
    required this.value,
  }) : super();

  static ResponseQrCode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseQrCode(
      value: QrCode.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final QrCode value;

  ResponseQrCode copyWith({
    QrCode? value,
  }) {
    return ResponseQrCode(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(84);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseQrCode
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseQrCode';
  }
}

@immutable
class ResponseFreeSuggestions extends Response {
  const ResponseFreeSuggestions({
    required this.value,
  }) : super();

  static ResponseFreeSuggestions load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFreeSuggestions(
      value: TraitHelpers.deserializeVectorFreeSuggestion(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<FreeSuggestion> value;

  ResponseFreeSuggestions copyWith({
    List<FreeSuggestion>? value,
  }) {
    return ResponseFreeSuggestions(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(85);
    TraitHelpers.serializeVectorFreeSuggestion(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFreeSuggestions
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFreeSuggestions';
  }
}

@immutable
class ResponseAgent extends Response {
  const ResponseAgent({
    required this.value,
  }) : super();

  static ResponseAgent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAgent(
      value: AgentView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentView value;

  ResponseAgent copyWith({
    AgentView? value,
  }) {
    return ResponseAgent(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(86);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAgent
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAgent';
  }
}

@immutable
class ResponseAgentSetupProblems extends Response {
  const ResponseAgentSetupProblems({
    required this.value,
  }) : super();

  static ResponseAgentSetupProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAgentSetupProblems(
      value: TraitHelpers.deserializeVectorAgentSetupProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<AgentSetupProblem> value;

  ResponseAgentSetupProblems copyWith({
    List<AgentSetupProblem>? value,
  }) {
    return ResponseAgentSetupProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(87);
    TraitHelpers.serializeVectorAgentSetupProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAgentSetupProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAgentSetupProblems';
  }
}

@immutable
class ResponseAgentTest extends Response {
  const ResponseAgentTest({
    required this.value,
  }) : super();

  static ResponseAgentTest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAgentTest(
      value: AgentTest.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentTest value;

  ResponseAgentTest copyWith({
    AgentTest? value,
  }) {
    return ResponseAgentTest(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(88);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAgentTest
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAgentTest';
  }
}

@immutable
class ResponseChats extends Response {
  const ResponseChats({
    required this.value,
  }) : super();

  static ResponseChats load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseChats(
      value: TraitHelpers.deserializeVectorChatCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ChatCard> value;

  ResponseChats copyWith({
    List<ChatCard>? value,
  }) {
    return ResponseChats(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(89);
    TraitHelpers.serializeVectorChatCard(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseChats
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseChats';
  }
}

@immutable
class ResponseChat extends Response {
  const ResponseChat({
    required this.value,
  }) : super();

  static ResponseChat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseChat(
      value: ChatView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ChatView value;

  ResponseChat copyWith({
    ChatView? value,
  }) {
    return ResponseChat(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(90);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseChat
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseChat';
  }
}

@immutable
class ResponseChatTurn extends Response {
  const ResponseChatTurn({
    required this.value,
  }) : super();

  static ResponseChatTurn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseChatTurn(
      value: ChatTurn.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ChatTurn value;

  ResponseChatTurn copyWith({
    ChatTurn? value,
  }) {
    return ResponseChatTurn(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(91);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseChatTurn
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseChatTurn';
  }
}

@immutable
class ResponseAgentProposal extends Response {
  const ResponseAgentProposal({
    required this.value,
  }) : super();

  static ResponseAgentProposal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAgentProposal(
      value: AgentProposal.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AgentProposal value;

  ResponseAgentProposal copyWith({
    AgentProposal? value,
  }) {
    return ResponseAgentProposal(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(92);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAgentProposal
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAgentProposal';
  }
}

@immutable
class ResponseAgentChanges extends Response {
  const ResponseAgentChanges({
    required this.value,
  }) : super();

  static ResponseAgentChanges load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAgentChanges(
      value: TraitHelpers.deserializeVectorAgentProposal(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<AgentProposal> value;

  ResponseAgentChanges copyWith({
    List<AgentProposal>? value,
  }) {
    return ResponseAgentChanges(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(93);
    TraitHelpers.serializeVectorAgentProposal(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAgentChanges
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAgentChanges';
  }
}

@immutable
class ResponseAccount extends Response {
  const ResponseAccount({
    required this.value,
  }) : super();

  static ResponseAccount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseAccount(
      value: AccountView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final AccountView value;

  ResponseAccount copyWith({
    AccountView? value,
  }) {
    return ResponseAccount(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(94);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseAccount
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseAccount';
  }
}

@immutable
class ResponseOtherAccount extends Response {
  const ResponseOtherAccount({
    required this.value,
  }) : super();

  static ResponseOtherAccount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseOtherAccount(
      value: OtherAccount.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final OtherAccount value;

  ResponseOtherAccount copyWith({
    OtherAccount? value,
  }) {
    return ResponseOtherAccount(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(95);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseOtherAccount
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseOtherAccount';
  }
}

@immutable
class ResponseServerCall extends Response {
  const ResponseServerCall({
    required this.value,
  }) : super();

  static ResponseServerCall load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseServerCall(
      value: ServerCall.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ServerCall value;

  ResponseServerCall copyWith({
    ServerCall? value,
  }) {
    return ResponseServerCall(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(96);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseServerCall
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseServerCall';
  }
}

@immutable
class ResponseSynced extends Response {
  const ResponseSynced({
    required this.value,
  }) : super();

  static ResponseSynced load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSynced(
      value: Synced.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Synced value;

  ResponseSynced copyWith({
    Synced? value,
  }) {
    return ResponseSynced(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(97);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSynced
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSynced';
  }
}

@immutable
class ResponseConflicts extends Response {
  const ResponseConflicts({
    required this.value,
  }) : super();

  static ResponseConflicts load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseConflicts(
      value: TraitHelpers.deserializeVectorConflict(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<Conflict> value;

  ResponseConflicts copyWith({
    List<Conflict>? value,
  }) {
    return ResponseConflicts(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(98);
    TraitHelpers.serializeVectorConflict(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseConflicts
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseConflicts';
  }
}

@immutable
class ResponsePlanTable extends Response {
  const ResponsePlanTable({
    required this.value,
  }) : super();

  static ResponsePlanTable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponsePlanTable(
      value: PlanTable.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PlanTable value;

  ResponsePlanTable copyWith({
    PlanTable? value,
  }) {
    return ResponsePlanTable(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(99);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponsePlanTable
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponsePlanTable';
  }
}

@immutable
class ResponseWeightCheck extends Response {
  const ResponseWeightCheck({
    this.value,
  }) : super();

  static ResponseWeightCheck load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseWeightCheck(
      value: TraitHelpers.deserializeOptionUnusualWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final UnusualWeight? value;

  ResponseWeightCheck copyWith({
    UnusualWeight? Function()? value,
  }) {
    return ResponseWeightCheck(
      value: value == null ? this.value : value(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(100);
    TraitHelpers.serializeOptionUnusualWeight(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseWeightCheck
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseWeightCheck';
  }
}

@immutable
class ResponseCheckIn extends Response {
  const ResponseCheckIn({
    required this.value,
  }) : super();

  static ResponseCheckIn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCheckIn(
      value: CheckInView.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CheckInView value;

  ResponseCheckIn copyWith({
    CheckInView? value,
  }) {
    return ResponseCheckIn(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(101);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCheckIn
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCheckIn';
  }
}

@immutable
class ResponseCheckInProblems extends Response {
  const ResponseCheckInProblems({
    required this.value,
  }) : super();

  static ResponseCheckInProblems load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCheckInProblems(
      value: TraitHelpers.deserializeVectorCheckInProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CheckInProblem> value;

  ResponseCheckInProblems copyWith({
    List<CheckInProblem>? value,
  }) {
    return ResponseCheckInProblems(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(102);
    TraitHelpers.serializeVectorCheckInProblem(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCheckInProblems
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCheckInProblems';
  }
}

@immutable
class ResponseCardioWeeks extends Response {
  const ResponseCardioWeeks({
    required this.value,
  }) : super();

  static ResponseCardioWeeks load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseCardioWeeks(
      value: TraitHelpers.deserializeVectorCardioWeekView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<CardioWeekView> value;

  ResponseCardioWeeks copyWith({
    List<CardioWeekView>? value,
  }) {
    return ResponseCardioWeeks(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(103);
    TraitHelpers.serializeVectorCardioWeekView(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseCardioWeeks
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseCardioWeeks';
  }
}

@immutable
class ResponseSetClips extends Response {
  const ResponseSetClips({
    required this.value,
  }) : super();

  static ResponseSetClips load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseSetClips(
      value: TraitHelpers.deserializeVectorSetClip(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<SetClip> value;

  ResponseSetClips copyWith({
    List<SetClip>? value,
  }) {
    return ResponseSetClips(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(104);
    TraitHelpers.serializeVectorSetClip(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseSetClips
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseSetClips';
  }
}

@immutable
class ResponseLooseClips extends Response {
  const ResponseLooseClips({
    required this.value,
  }) : super();

  static ResponseLooseClips load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseLooseClips(
      value: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<String> value;

  ResponseLooseClips copyWith({
    List<String>? value,
  }) {
    return ResponseLooseClips(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(105);
    TraitHelpers.serializeVectorStr(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseLooseClips
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseLooseClips';
  }
}

@immutable
class ResponseClipAngle extends Response {
  const ResponseClipAngle({
    this.value,
  }) : super();

  static ResponseClipAngle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseClipAngle(
      value: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double? value;

  ResponseClipAngle copyWith({
    double? Function()? value,
  }) {
    return ResponseClipAngle(
      value: value == null ? this.value : value(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(106);
    TraitHelpers.serializeOptionF64(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseClipAngle
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseClipAngle';
  }
}

@immutable
class ResponseClipHeads extends Response {
  const ResponseClipHeads({
    required this.value,
  }) : super();

  static ResponseClipHeads load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseClipHeads(
      value: TraitHelpers.deserializeVectorClipHead(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<ClipHead> value;

  ResponseClipHeads copyWith({
    List<ClipHead>? value,
  }) {
    return ResponseClipHeads(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(107);
    TraitHelpers.serializeVectorClipHead(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseClipHeads
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseClipHeads';
  }
}

@immutable
class ResponseFoundClips extends Response {
  const ResponseFoundClips({
    required this.value,
  }) : super();

  static ResponseFoundClips load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseFoundClips(
      value: TraitHelpers.deserializeVectorFoundClip(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<FoundClip> value;

  ResponseFoundClips copyWith({
    List<FoundClip>? value,
  }) {
    return ResponseFoundClips(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(108);
    TraitHelpers.serializeVectorFoundClip(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseFoundClips
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseFoundClips';
  }
}

@immutable
class ResponseRoutesHere extends Response {
  const ResponseRoutesHere({
    required this.value,
  }) : super();

  static ResponseRoutesHere load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRoutesHere(
      value: TraitHelpers.deserializeVectorRouteHere(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final List<RouteHere> value;

  ResponseRoutesHere copyWith({
    List<RouteHere>? value,
  }) {
    return ResponseRoutesHere(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(109);
    TraitHelpers.serializeVectorRouteHere(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRoutesHere
      && listEquals(value, other.value);
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRoutesHere';
  }
}

@immutable
class ResponseRouteToSend extends Response {
  const ResponseRouteToSend({
    this.value,
  }) : super();

  static ResponseRouteToSend load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRouteToSend(
      value: TraitHelpers.deserializeOptionRouteToSend(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final RouteToSend? value;

  ResponseRouteToSend copyWith({
    RouteToSend? Function()? value,
  }) {
    return ResponseRouteToSend(
      value: value == null ? this.value : value(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(110);
    TraitHelpers.serializeOptionRouteToSend(value, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRouteToSend
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRouteToSend';
  }
}

@immutable
class ResponseRouteTaken extends Response {
  const ResponseRouteTaken({
    required this.value,
  }) : super();

  static ResponseRouteTaken load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ResponseRouteTaken(
      value: TakenRoute.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final TakenRoute value;

  ResponseRouteTaken copyWith({
    TakenRoute? value,
  }) {
    return ResponseRouteTaken(
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(111);
    value.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ResponseRouteTaken
      && value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'ResponseRouteTaken';
  }
}
