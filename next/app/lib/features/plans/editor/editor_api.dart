/// What the plan editor asks the core.
library;

import '../../../bridge/core.dart';

/// Text that could be read, or where and why it could not.
class ReadText<T> {
  const ReadText(this.value, this.problem);

  final T? value;
  final TextProblem? problem;
}

extension EditorCore on Core {
  Future<ProgramForm> programForm(String? id) async =>
      (await ask(RequestProgramForm(id: id)) as ResponseProgramForm).value;

  Future<FormView> formView(ProgramForm form) async =>
      (await ask(RequestFormView(form: form)) as ResponseFormView).value;

  Future<Draft> draft(String? id) async => (await ask(RequestDraft(id: id)) as ResponseDraft).value;

  Future<void> keepDraft(ProgramForm form) => ask(RequestKeepDraft(form: form));

  Future<List<DraftCard>> drafts() async =>
      (await ask(const RequestDrafts()) as ResponseDrafts).value;

  Future<List<DraftCard>> dropDraft(String? id) async =>
      (await ask(RequestDropDraft(id: id)) as ResponseDrafts).value;

  /// [ResponseSavedProgram], [ResponseProgramProblems] or [ResponseNewerProgram].
  Future<Response> saveProgram(ProgramForm form, {required String newId, bool asCopy = false}) =>
      ask(RequestSaveProgram(form: form, newId: newId, asCopy: asCopy));

  /// Null while a number in them is wrong.
  Future<String?> setsText(List<GroupForm> groups) async =>
      switch (await ask(RequestSetsText(groups: groups))) {
        ResponseText(:final value) => value,
        _ => null,
      };

  Future<ReadText<List<GroupForm>>> readSets(String text) async =>
      switch (await ask(RequestReadSets(text: text))) {
        ResponseSets(:final value) => ReadText(value, null),
        ResponseTextProblem(:final value) => ReadText(null, value),
        final other => throw StateError('$other'),
      };

  Future<String?> dayText(DayForm day) async => switch (await ask(RequestDayText(day: day))) {
    ResponseText(:final value) => value,
    _ => null,
  };

  Future<ReadText<DayForm>> readDay(String text, DayForm day) async =>
      switch (await ask(RequestReadDay(text: text, day: day))) {
        ResponseDayForm(:final value) => ReadText(value, null),
        ResponseTextProblem(:final value) => ReadText(null, value),
        final other => throw StateError('$other'),
      };

  /// How the weight of an exercise moves; null for rules of the lifter's own.
  Future<PatternForm?> pattern(SlotForm slot, TrackForm? track) async =>
      (await ask(RequestPattern(slot: slot, track: track)) as ResponsePattern).value;

  Future<Patterned> applyPattern(
    SlotForm slot,
    TrackForm? track,
    PatternForm pattern, {
    required String newTrack,
  }) async => (await ask(
    RequestApplyPattern(slot: slot, track: track, pattern: pattern, newTrack: newTrack),
  ) as ResponsePatterned).value;
}
