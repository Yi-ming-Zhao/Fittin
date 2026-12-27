/// The plan that is being changed: the draft, what the core says about it, and keeping it.
/// Every change is kept in the core at once, so leaving the page or closing the app loses
/// nothing; a draft ends when it is saved or dropped.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../app/ids.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import 'editor_api.dart';
import 'editor_strings.dart';
import 'plan_draft.dart';

/// A problem with where to go for it.
@immutable
class PlanProblem {
  const PlanProblem(this.fault, this.place, {this.run, this.day, this.slot});

  final ProgramFault fault;
  final ProgramPlace place;
  final RunAt? run;
  final DayAt? day;
  final SlotAt? slot;

  /// The part of the plan that is not on a page of a day.
  bool get isMax => place.lift != null || place.review != null;
}

class PlanEditor extends ChangeNotifier {
  PlanEditor(this.app, {required this.id, required this.copies});

  final AppState app;

  /// The program that is changed; null for a new one.
  final String? id;

  /// Saving makes a copy: the program is built in, or it is being trained.
  final bool copies;

  PlanDraft? _draft;
  PlanDraft? _original;
  Failure? failure;

  /// The draft was there before this page was opened.
  bool wasKept = false;

  /// What the page of the plan will show. It follows the draft a moment later.
  ProgramView? view;
  List<PlanProblem> problems = const [];

  /// Problems are told from the start for a plan there was; a new one is not finished, so
  /// they wait for the first Save.
  late bool strict = id != null;

  /// Made once, so that saving again after a failure saves one program.
  final _newId = 'user-program:${newId()}';
  bool saving = false;

  PlanDraft? get draft => _draft;
  bool get isNew => id == null;
  bool get changed => _draft != null && !identical(_draft, _original);

  /// The plan as it is saved now.
  PlanDraft? get original => _original;
  Strings get s => app.s;

  bool _closed = false;

  Future<void> load() async {
    failure = null;
    notifyListeners();
    final loaded = await app.attempt(() async {
      try {
        final form = await app.core.programForm(id);
        return (form, (await app.core.draft(id)).form, null);
      } on CoreFailed catch (error) {
        return (null, null, error.failure);
      }
    });
    if (loaded == null || _closed) return;
    final (form, kept, failed) = loaded;
    failure = failed;
    if (form != null) {
      _original = PlanDraft.of(form);
      _draft = kept == null || kept == form ? _original : PlanDraft.of(kept);
      wasKept = changed;
      _past.clear();
      _ahead.clear();
      // Saved again since the draft was begun, here or on another device.
      stale = !copies && kept != null && kept.version < form.version;
      _look();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _typing?.cancel();
    super.dispose();
  }

  void _said() {
    if (!_closed) notifyListeners();
  }

  // ---- Changing ----

  /// Every change goes through here. With [undo] it is told in a toast that takes it back.
  void change(PlanDraft Function(PlanDraft draft) change, {String? undo}) {
    final before = _draft;
    if (before == null) return;
    final after = change(before);
    if (identical(after, before)) return;
    // What it would take back is no longer the last thing done.
    app.toasts.hide();
    // What is typed or stepped in one go is one step.
    if (undo != null || _typing == null) {
      _past.add(before);
      if (_past.length > 100) _past.removeAt(0);
    }
    _ahead.clear();
    _typing?.cancel();
    _typing = undo != null ? null : Timer(const Duration(milliseconds: 700), () => _typing = null);
    _set(after);
    if (undo == null) return;
    app.say(undo, action: s.es('undo'), onAction: this.undo);
  }

  // ---- Undo, redo and the steps in between ----

  final _past = <PlanDraft>[], _ahead = <PlanDraft>[];
  Timer? _typing;

  bool get canUndo => _past.isNotEmpty;
  bool get canRedo => _ahead.isNotEmpty;

  /// Every state since the page was opened, the oldest first, and which one is shown.
  (List<PlanDraft>, int) get steps => ([..._past, ?_draft, ..._ahead.reversed], _past.length);

  void undo() => goTo(_past.length - 1);
  void redo() => goTo(_past.length + 1);

  /// Shows a state of [steps]. The later ones are kept until something is changed.
  void goTo(int step) {
    final (all, now) = steps;
    if (_closed || step < 0 || step >= all.length || step == now) return;
    app.toasts.hide();
    _typing?.cancel();
    _typing = null;
    _past
      ..clear()
      ..addAll(all.take(step));
    _ahead
      ..clear()
      ..addAll(all.skip(step + 1).toList().reversed);
    _set(all[step]);
  }

  void _set(PlanDraft draft) {
    if (_closed) return;
    _draft = draft;
    notifyListeners();
    _look();
    _keep();
  }

  /// Everything as it was when the page was opened first.
  Future<void> startOver() async {
    if (_original == null) return;
    wasKept = false;
    stale = false;
    change((_) => _original!);
  }

  // ---- What the core says and keeps ----

  bool _looking = false, _lookAgain = false;
  bool _keeping = false, _keepAgain = false;

  /// Asks once more when something changed meanwhile, so the last answer is of the last
  /// draft, and a fast typist does not queue questions.
  Future<void> _look() async {
    if (_looking) {
      _lookAgain = true;
      return;
    }
    _looking = true;
    do {
      _lookAgain = false;
      final draft = _draft!;
      final seen = await app.attempt(() => app.core.formView(draft.form));
      if (_closed || seen == null) break;
      view = seen.program;
      problems = placed(draft, seen.problems);
      if (!_lookAgain) _said();
    } while (_lookAgain);
    _looking = false;
  }

  Future<void> _keep() async {
    if (_keeping) {
      _keepAgain = true;
      return;
    }
    _keeping = true;
    do {
      _keepAgain = false;
      // Not when the page is closed: what was changed last must still be kept.
      await app.attempt(() => changed ? app.core.keepDraft(_draft!.form) : app.core.dropDraft(id));
    } while (_keepAgain && !saving);
    _keeping = false;
  }

  /// The problems with their places in the draft, each once: equal weeks have the same.
  static List<PlanProblem> placed(PlanDraft draft, List<ProgramProblem> problems) {
    final found = <String, PlanProblem>{};
    for (final ProgramProblem(:place, problem: fault) in problems) {
      RunAt? run;
      if (place.block case final block?) run = draft.runOf(block, place.week ?? 0);
      final day = run != null && place.day != null ? run.day(place.day!) : null;
      var slot = day != null && place.slot != null ? day.slot(place.slot!) : null;
      if (slot == null && place.track != null) {
        // A track is changed on the page of its first exercise.
        final id = draft.base.tracks[place.track!].id;
        slot = draft.slots.where((one) => one.$2.track == id).firstOrNull?.$1;
      }
      final key = [
        fault, run?.block, run?.run, place.day, place.slot, place.track, place.stage, //
        place.group, place.rule, place.lift, place.review,
      ].join('/');
      found.putIfAbsent(
        key,
        () => PlanProblem(fault, place, run: run, day: day ?? slot?.day, slot: slot),
      );
    }
    return [...found.values];
  }

  List<PlanProblem> get shownProblems => strict ? problems : const [];

  // ---- Saving ----

  /// The saved program; null when it was not saved: then [problems] say why, or the
  /// failure was told, or [newer] is true.
  Future<SavedProgram?> save({bool asCopy = false, required void Function() retry}) async {
    if (saving || _draft == null) return null;
    saving = true;
    strict = true;
    newer = false;
    notifyListeners();
    final draft = _draft!;
    final answer = await app.attempt(
      () => app.core.saveProgram(draft.form, newId: _newId, asCopy: asCopy),
      retry: retry,
    );
    saving = false;
    SavedProgram? saved;
    switch (answer) {
      case ResponseSavedProgram(:final value):
        saved = value;
        _original = draft;
      case ResponseProgramProblems(:final value):
        problems = placed(draft, value);
      case ResponseNewerProgram():
        newer = true;
      default:
    }
    _said();
    return saved;
  }

  /// The plan was saved elsewhere since the draft was begun.
  bool newer = false;

  /// The same, seen when the draft was opened again.
  bool stale = false;

  /// The plan as it is saved now, to compare the draft with. The draft stays.
  Future<PlanDraft?> readSaved() async {
    final form = await app.attempt(() => app.core.programForm(id));
    if (form == null || _closed) return null;
    _original = PlanDraft.of(form);
    // Whoever saved it on this device let go of the draft; it is kept once more.
    await _keep();
    return _original;
  }
}
