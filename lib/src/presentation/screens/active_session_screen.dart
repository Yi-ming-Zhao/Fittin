import '../widgets/drop_segment_editor.dart';
import '../widgets/strength_hardware.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/local/local_workout_log_repository.dart';
import '../../domain/models/workout_log.dart';
import '../../application/services/today_workout_gateway.dart';
import '../widgets/set_clip_review.dart';
import '../widgets/gym_rack_settings.dart';
import '../widgets/set_observations.dart';
import '../../application/sync_refresh_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/application/exercise_library_provider.dart';
import 'package:fittin_v2/src/application/fittin_theme_provider.dart';
import 'package:fittin_v2/src/application/ui_settings_provider.dart';
import 'package:fittin_v2/src/application/user_content_provider.dart';
import 'package:fittin_v2/src/domain/models/custom_exercise.dart';
import 'package:fittin_v2/src/domain/exercise_library.dart';
import 'package:fittin_v2/src/presentation/widgets/dumbbell_weight_preview.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:fittin_v2/src/presentation/localization/app_strings.dart';
import 'package:fittin_v2/src/presentation/localization/plan_text.dart';
import 'package:fittin_v2/src/presentation/theme/fittin_theme.dart';
import 'package:fittin_v2/src/presentation/widgets/dashboard_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/weight_tools_sheet.dart';
import 'package:fittin_v2/src/presentation/widgets/exercise_catalog_sheet.dart';

final _sessionHistory = FutureProvider.autoDispose<List<WorkoutLog>>((ref) {
  ref.watch(syncRefreshProvider);
  return ref.watch(localWorkoutLogRepositoryProvider).fetchAllWorkoutLogs();
});

class ActiveSessionScreen extends ConsumerStatefulWidget {
  const ActiveSessionScreen({
    super.key,
    this.editingHistory = false,
    this.freeTraining = false,
    this.completedAt,
    this.onCompletedAtChanged,
  });

  final bool editingHistory;
  final bool freeTraining;
  final DateTime? completedAt;
  final ValueChanged<DateTime>? onCompletedAtChanged;

  @override
  ConsumerState<ActiveSessionScreen> createState() =>
      _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends ConsumerState<ActiveSessionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _completionController;
  DateTime? _completedAt;
  bool _awake = false, _blind = true;
  static const _display = MethodChannel('fittin/gym-display');
  Future<void> _platform(String method, dynamic data) async {
    try {
      await _display.invokeMethod<void>(method, data);
    } on MissingPluginException {
      /* optional platform capability */
    } on PlatformException {
      /* local timer remains authoritative */
    }
  }

  @override
  void initState() {
    super.initState();
    _completedAt = widget.completedAt;
    _completionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _receiptTimer?.cancel();
    if (_awake) unawaited(_platform('awake', false));
    _completionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(activeSessionProvider);
    final template = ref.watch(activeTemplateProvider).valueOrNull;
    final locale = ref.watch(appLocaleProvider);
    final exerciseLibrary = ref.watch(exerciseLibraryProvider).valueOrNull;
    final exerciseCatalog =
        ref.watch(exerciseCatalogProvider).valueOrNull ?? const [];
    final strings = AppStrings.of(context, ref);
    final notifier = ref.read(activeSessionProvider.notifier);
    final theme = Theme.of(context);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);
    final recordingMode = ref.watch(workoutRecordingModeProvider);
    final workout = sessionState.activeWorkout;
    ref.listen(
      activeSessionProvider.select((s) => s.activeWorkout?.restEndsAt),
      (old, next) {
        if (!widget.editingHistory) {
          unawaited(
            _platform('rest', {
              'until': next?.millisecondsSinceEpoch ?? 0,
              'title': strings.isChinese ? 'Fittin · 组间休息' : 'Fittin · Rest',
            }),
          );
        }
      },
    );

    if (sessionState.isLoading && workout == null) {
      return Scaffold(
        body: Semantics(
          label: strings.loadingActiveWorkout,
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (workout == null) {
      return Scaffold(
        body: Center(
          child: Text(
            sessionState.errorMessage ?? strings.noActiveWorkoutSession,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    String localizedExercise(ExerciseSessionState exercise) {
      for (final item in exerciseCatalog) {
        if (item.id == exercise.exerciseId) {
          return item.displayName(locale.code);
        }
      }
      final canonical = exerciseLibrary?.findKnown(
        exerciseId: exercise.exerciseId,
        name: exercise.exerciseName,
      );
      if (canonical != null) {
        return canonical.displayName(locale.code);
      }
      if (template == null) return exercise.exerciseName;
      try {
        return localizedExerciseName(
          template.findExerciseById(exercise.id),
          locale,
          library: exerciseLibrary,
        );
      } on StateError {
        return exercise.exerciseName;
      }
    }

    final slot = workout.exercises[workout.currentExerciseIndex];
    final currentExercise = slot.identityAt(_resolveCurrentSetIndex(slot));
    final currentExerciseName = localizedExercise(currentExercise);
    final catalogItem = exerciseCatalog
        .where((item) => item.id == currentExercise.exerciseId)
        .firstOrNull;
    final builtIn = exerciseLibrary?.findKnown(
      exerciseId: currentExercise.exerciseId,
      name: currentExercise.exerciseName,
    );
    final equipment = catalogItem?.equipment ?? builtIn?.equipment;
    final loadSemantics = catalogItem?.loadSemantics ?? builtIn?.loadSemantics;
    final resolvedSetIndex = _resolveCurrentSetIndex(currentExercise);
    final currentSet = currentExercise.sets[resolvedSetIndex];
    final displayUnit = _supportsUnitToggle(currentExercise.displayLoadUnit)
        ? currentExercise.displayLoadUnit
        : LoadUnits.kg;
    final displayWeight = convertWeight(
      currentSet.weight,
      LoadUnits.kg,
      displayUnit,
    );
    final displayTargetWeight = convertWeight(
      currentSet.targetWeight,
      LoadUnits.kg,
      displayUnit,
    );
    final equipmentPreview = equipment == ExerciseEquipment.dumbbell
        ? DumbbellWeightPreview(
            theme: fittinTheme,
            weight: displayWeight,
            unit: displayUnit,
            perHand: loadSemantics == ExerciseLoadSemantics.perDumbbell,
            isChinese: strings.isChinese,
          )
        : null;
    final rack = ref.watch(gymRacksProvider).valueOrNull?.firstOrNull;
    double nextLoad(int direction) =>
        rack?.nextLoad(
          displayWeight,
          displayUnit,
          direction,
          dumbbell: equipment == ExerciseEquipment.dumbbell,
        ) ??
        (displayWeight + direction * (displayUnit == LoadUnits.lbs ? 5 : 2.5))
            .clamp(0, double.infinity)
            .toDouble();
    final retest = currentExercise.stageId == 't1-retest';
    final reset = currentExercise.stageId == 't2-restart';
    SessionSetState? lastComparable() {
      for (var i = resolvedSetIndex - 1; i >= 0; i--) {
        final s = slot.sets[i], identity = slot.identityAt(i);
        if (s.isCompleted &&
            !s.isSkipped &&
            identity.exerciseId == currentExercise.exerciseId &&
            identity.displayLoadUnit == currentExercise.displayLoadUnit &&
            s.equipmentContext == currentSet.equipmentContext) {
          return s;
        }
      }
      return null;
    }

    Future<void> editReps() async {
      final zh = strings.isChinese;
      var input = currentSet.completedReps.toString();
      final result = await showDialog<int>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) {
            final n = int.tryParse(input);
            return AlertDialog(
              title: Text(zh ? '实做次数' : 'Actual reps'),
              content: TextFormField(
                initialValue: input,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                onChanged: (s) => update(() => input = s),
                onFieldSubmitted: (_) {
                  if (n != null) Navigator.pop(ctx, n);
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(strings.cancel),
                ),
                FilledButton(
                  onPressed: n == null ? null : () => Navigator.pop(ctx, n),
                  child: Text(strings.saveChanges),
                ),
              ],
            );
          },
        ),
      );
      if (result != null &&
          mounted &&
          identical(ref.read(activeSessionProvider).activeWorkout, workout)) {
        notifier.updateReps(resolvedSetIndex, result);
      }
    }

    void recordSet() {
      if ((retest ||
              reset ||
              (currentExercise.isSubstituted &&
                  loadSemantics != ExerciseLoadSemantics.bodyweight)) &&
          currentSet.weight <= 0) {
        _editWeight(
          strings,
          theme: fittinTheme,
          currentValue: displayWeight,
          displayUnit: displayUnit,
          onSubmit: (weight) {
            if (weight.isFinite && weight > 0) {
              notifier.updateWeightFromDisplayUnit(
                resolvedSetIndex,
                weight,
                displayUnit: displayUnit,
              );
              _handleCompleteSet(notifier, resolvedSetIndex);
            }
          },
        );
        return;
      }
      _handleCompleteSet(notifier, resolvedSetIndex);
    }

    final history = ref.watch(_sessionHistory);
    SetLog? previous;
    if (!widget.editingHistory) {
      for (final log in history.valueOrNull ?? const <WorkoutLog>[]) {
        final matching = log.exercises.where(
          (e) => e.exerciseDefinitionId == currentExercise.exerciseId,
        );
        final done = matching
            .expand((e) => e.sets)
            .where(
              (s) =>
                  s.countsAsWork &&
                  s.equipmentContext == currentSet.equipmentContext,
            )
            .toList();
        if (done.isNotEmpty) {
          previous = done[resolvedSetIndex.clamp(0, done.length - 1)];
          break;
        }
      }
    }
    final lastLabel = previous == null
        ? (history.hasError
              ? (strings.isChinese ? '历史暂不可用' : 'History unavailable')
              : (strings.isChinese ? '暂无同动作记录' : 'No previous set'))
        : '${_formatDisplayWeight(convertWeight(previous.weight, LoadUnits.kg, displayUnit), displayUnit)} × ${previous.completedReps}${previous.completedRpe != null && previous.effortSource == 'self' ? ' · @${previous.completedRpe}' : ''}';
    final allDone = workout.exercises.every(
      (e) => e.sets.every((s) => s.isCompleted || s.isSkipped),
    );
    final kgBarWeight = ref.watch(kgBarWeightProvider);
    final lbBarWeight = ref.watch(lbBarWeightProvider);
    final compactWorkoutTitle = _buildWorkoutContextTitle(
      strings: strings,
      workout: workout,
      displayName: _localizedWorkoutName(template, workout, locale),
      currentStageId: currentExercise.stageId,
    );
    final collarKg = ref.watch(defaultCollarProvider).valueOrNull ?? 0;
    PlateBreakdownResult assemble(double load) =>
        rack?.load(load, displayUnit).layout ??
        computePlateBreakdown(
          totalWeight: load,
          collarEach: convertWeight(collarKg, LoadUnits.kg, displayUnit),
          unit: displayUnit,
          barWeight: displayUnit == LoadUnits.lbs ? lbBarWeight : kgBarWeight,
        );
    final plateBreakdown =
        currentExercise.showsPlateBreakdown && _supportsUnitToggle(displayUnit)
        ? assemble(displayWeight)
        : null;
    String? plateCue;
    if (plateBreakdown != null) {
      final zh = strings.isChinese;
      final prev = lastComparable();
      if (prev != null) {
        final change = perSidePlateChanges(
          assemble(convertWeight(prev.weight, LoadUnits.kg, displayUnit)),
          plateBreakdown,
        );
        if (change != null) {
          final ops = change
              .map(
                (p) =>
                    '${p.count < 0 ? (zh ? "取下" : "remove") : (zh ? "装上" : "add")} ${_formatWeightValue(p.weight)} ${plateBreakdown.unit == LoadUnits.kg ? "kg" : "lb"} × ${p.count.abs()}',
              )
              .join(zh ? '，' : ', ');
          plateCue = change.isEmpty
              ? (zh
                    ? '按本馆配置：每侧不用换片。'
                    : 'At this gym: no plate change per side.')
              : (zh
                    ? '按本馆配置，对照上组每侧：$ops'
                    : 'At this gym, per side vs last set: $ops');
        }
      }
      if (!plateBreakdown.exact) {
        final actual = _formatDisplayWeight(
          convertWeight(
            plateBreakdown.mountedWeight,
            plateBreakdown.unit,
            displayUnit,
          ),
          displayUnit,
        );
        plateCue = [
          zh
              ? '现有配置可装 $actual，不等于输入重量。'
              : 'Available load: $actual, not the entered weight.',
          if (plateCue != null) plateCue,
        ].join(' ');
      }
    }
    Future<void> editDrops() async {
      final values = await editDropSegments(
        context,
        zh: strings.isChinese,
        prescription: false,
        segments: currentSet.dropActuals,
        targets: currentSet.dropTargets,
        unit: displayUnit,
      );
      if (values != null &&
          mounted &&
          identical(workout, ref.read(activeSessionProvider).activeWorkout)) {
        notifier.updateDropActuals(resolvedSetIndex, values);
      }
    }

    final page = DashboardPageScaffold(
      scrollable: false,
      extendBody: false,
      safeAreaBottom: true,
      topPadding: 12,
      bottomPadding: 12,
      children: [
        if (widget.editingHistory && _completedAt != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('history-edit-date'),
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(
                '${_completedAt!.year}-${_completedAt!.month.toString().padLeft(2, '0')}-${_completedAt!.day.toString().padLeft(2, '0')} ${TimeOfDay.fromDateTime(_completedAt!).format(context)}',
              ),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _completedAt!,
                  firstDate: DateTime(1970),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (date == null || !context.mounted) return;
                final time = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_completedAt!),
                );
                if (time == null || !mounted) return;
                final next = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                );
                setState(() => _completedAt = next);
                widget.onCompletedAtChanged?.call(next);
              },
            ),
          ),
        _SessionHeader(
          theme: fittinTheme,
          strings: strings,
          workoutTitle: compactWorkoutTitle,
          exerciseName: currentExerciseName,
          tier: currentExercise.tier,
          setIndex: resolvedSetIndex,
          totalSets: currentExercise.sets.length,
          displayUnit: displayUnit,
          canSwitchUnit: _supportsUnitToggle(displayUnit),
          onToggleUnit: () => notifier.switchExerciseDisplayUnit(
            displayUnit == LoadUnits.kg ? LoadUnits.lbs : LoadUnits.kg,
          ),
          onOpenTools: () => _openWeightTools(
            dumbbell: equipment == ExerciseEquipment.dumbbell,
            perHand: loadSemantics == ExerciseLoadSemantics.perDumbbell,
            exerciseName: currentExerciseName,
            weight: displayWeight,
            unit: displayUnit,
            onApply: (value, unit) {
              notifier.updateWeightFromDisplayUnit(
                resolvedSetIndex,
                value,
                displayUnit: unit,
              );
              notifier.switchExerciseDisplayUnit(unit);
            },
          ),
          exercises: workout.exercises,
          activeExerciseIndex: workout.currentExerciseIndex,
          localizedExercise: localizedExercise,
          onSelectExercise: notifier.selectExercise,
          onReplaceExercise: () => _openExerciseReplacement(
            strings: strings,
            theme: fittinTheme,
            localeCode: locale.code,
            catalog: exerciseCatalog,
            workout: workout,
            notifier: notifier,
          ),
        ),
        if (sessionState.draftErrorMessage != null) ...[
          const SizedBox(height: 8),
          DashboardSurfaceCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  color: fittinTheme.danger,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sessionState.draftErrorMessage!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: fittinTheme.uiStyle(11, fittinTheme.fgDim),
                  ),
                ),
                TextButton(
                  onPressed: notifier.retryDraftSave,
                  child: Text(strings.retry),
                ),
              ],
            ),
          ),
        ],
        if (retest || reset)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              retest
                  ? (strings.isChinese
                        ? '复测五次最大重量：充分休息 2–3 天后，填入实际完成 5 次的重量。'
                        : '5RM retest: after 2–3 days of rest, enter the weight you actually lift for five reps.')
                  : (strings.isChinese
                        ? '重新开始 3×10：点按重量，选择略高于上轮 3×10 起始值的负重。'
                        : 'Restart 3×10: tap the weight and select a little more than your last 3×10 starting load.'),
              style: fittinTheme.uiStyle(13, fittinTheme.fg),
            ),
          ),
        const SizedBox(height: 10),
        Expanded(
          child: recordingMode == WorkoutRecordingMode.card
              ? _CardSetStack(
                  onEditReps: editReps,
                  theme: fittinTheme,
                  strings: strings,
                  setIndex: resolvedSetIndex,
                  totalSets: currentExercise.sets.length,
                  currentSet: currentSet,
                  lastLabel: lastLabel,
                  upcomingSets: currentExercise.sets
                      .skip(resolvedSetIndex + 1)
                      .take(2)
                      .toList(),
                  displayWeight: displayWeight,
                  displayTargetWeight: displayTargetWeight,
                  displayUnit: displayUnit,
                  step: (nextLoad(1) - displayWeight).abs(),
                  plateBreakdown: plateBreakdown,
                  plateCue: plateCue,
                  equipmentPreview: equipmentPreview,
                  completionController: _completionController,
                  onDecreaseReps: currentSet.completedReps > 0
                      ? () => notifier.updateReps(
                          resolvedSetIndex,
                          currentSet.completedReps - 1,
                        )
                      : null,
                  onIncreaseReps: () => notifier.updateReps(
                    resolvedSetIndex,
                    currentSet.completedReps + 1,
                  ),
                  onDecreaseWeight: () => notifier.updateWeightFromDisplayUnit(
                    resolvedSetIndex,
                    nextLoad(-1),
                    displayUnit: displayUnit,
                  ),
                  onIncreaseWeight: () => notifier.updateWeightFromDisplayUnit(
                    resolvedSetIndex,
                    nextLoad(1),
                    displayUnit: displayUnit,
                  ),
                  onEditWeight: () => _editWeight(
                    strings,
                    theme: fittinTheme,
                    currentValue: displayWeight,
                    displayUnit: displayUnit,
                    onSubmit: (value) => notifier.updateWeightFromDisplayUnit(
                      resolvedSetIndex,
                      value,
                      displayUnit: displayUnit,
                    ),
                  ),
                  onEditRpe: () => _editRpe(
                    strings,
                    theme: fittinTheme,
                    currentValue: currentSet.completedRpe,
                    onSubmit: (value) =>
                        notifier.updateCompletedRpe(resolvedSetIndex, value),
                  ),
                  onComplete: recordSet,
                  onCancel: () => notifier.cancelSet(resolvedSetIndex),
                  onPreviousSet: resolvedSetIndex > 0
                      ? () => notifier.selectSet(resolvedSetIndex - 1)
                      : null,
                  onNextSet: resolvedSetIndex < currentExercise.sets.length - 1
                      ? () => notifier.selectSet(resolvedSetIndex + 1)
                      : null,
                )
              : _TraditionalSetLogger(
                  theme: fittinTheme,
                  strings: strings,
                  setIndex: resolvedSetIndex,
                  totalSets: currentExercise.sets.length,
                  currentSet: currentSet,
                  displayWeight: displayWeight,
                  displayTargetWeight: displayTargetWeight,
                  displayUnit: displayUnit,
                  step: (nextLoad(1) - displayWeight).abs(),
                  plateBreakdown: plateBreakdown,
                  plateCue: plateCue,
                  equipmentPreview: equipmentPreview,
                  completionController: _completionController,
                  onDecreaseReps: currentSet.completedReps > 0
                      ? () => notifier.updateReps(
                          resolvedSetIndex,
                          currentSet.completedReps - 1,
                        )
                      : null,
                  onIncreaseReps: () => notifier.updateReps(
                    resolvedSetIndex,
                    currentSet.completedReps + 1,
                  ),
                  onDecreaseWeight: () => notifier.updateWeightFromDisplayUnit(
                    resolvedSetIndex,
                    nextLoad(-1),
                    displayUnit: displayUnit,
                  ),
                  onIncreaseWeight: () => notifier.updateWeightFromDisplayUnit(
                    resolvedSetIndex,
                    nextLoad(1),
                    displayUnit: displayUnit,
                  ),
                  onEditWeight: () => _editWeight(
                    strings,
                    theme: fittinTheme,
                    currentValue: displayWeight,
                    displayUnit: displayUnit,
                    onSubmit: (value) => notifier.updateWeightFromDisplayUnit(
                      resolvedSetIndex,
                      value,
                      displayUnit: displayUnit,
                    ),
                  ),
                  onEditRpe: () => _editRpe(
                    strings,
                    theme: fittinTheme,
                    currentValue: currentSet.completedRpe,
                    onSubmit: (value) =>
                        notifier.updateCompletedRpe(resolvedSetIndex, value),
                  ),
                  onComplete: recordSet,
                  onCancel: () => notifier.cancelSet(resolvedSetIndex),
                ),
        ),
        const SizedBox(height: 10),
        Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: _receipt != null && notifier.canUndoSet ? 0 : 1,
              child: _SetProgressRail(
                theme: fittinTheme,
                strings: strings,
                sets: currentExercise.sets,
                activeIndex: resolvedSetIndex,
                onSelect: notifier.selectSet,
              ),
            ),
            if (_receipt != null && notifier.canUndoSet)
              IgnorePointer(
                child: Semantics(liveRegion: true, child: Text(_receipt!)),
              ),
          ],
        ),
        if (workout.restEndsAt != null || workout.pausedRestSeconds != null)
          _StudioRest(
            workout: workout,
            zh: strings.isChinese,
            onAction: notifier.restControl,
          ),
        if (currentSet.targetRpe != null &&
            (!_blind || currentSet.completedRpe != null))
          Text('${strings.targetRpe} · ${currentSet.targetRpe}'),
        SizedBox(
          height: 48,
          child: Row(
            children: [
              if (!widget.editingHistory)
                SetClipButton(
                  logId: widget.freeTraining
                      ? 'free:${workout.workoutId}'
                      : workoutConclusionLogId(workout),
                  slot: currentExercise.id,
                  setId: currentSet.id,
                  zh: strings.isChinese,
                ),
              if (currentSet.dropTargets.isNotEmpty ||
                  currentSet.dropActuals.isNotEmpty)
                IconButton(
                  tooltip: strings.isChinese
                      ? '递减段：计划 ${currentSet.dropTargets.length}，实记 ${currentSet.dropActuals.length}'
                      : 'Drop segments: ${currentSet.dropTargets.length} planned, ${currentSet.dropActuals.length} recorded',
                  onPressed: editDrops,
                  icon: const Icon(Icons.format_list_numbered),
                ),
              if (notifier.canUndoSet)
                IconButton(
                  tooltip: strings.isChinese ? '撤销上一组' : 'Undo last set',
                  icon: const Icon(Icons.undo),
                  onPressed: notifier.undoSet,
                ),
              PopupMenuButton<String>(
                tooltip: strings.isChinese ? '本组工具' : 'Set options',
                onSelected: (item) async {
                  if (item == 'rpe') {
                    await _editRpe(
                      strings,
                      theme: fittinTheme,
                      currentValue: currentSet.completedRpe,
                      onSubmit: (v) =>
                          notifier.updateCompletedRpe(resolvedSetIndex, v),
                    );
                  }
                  if (item == 'details' && context.mounted) {
                    final result = await editSetObservation(
                      context,
                      strings.isChinese,
                      currentSet,
                    );
                    if (result != null &&
                        mounted &&
                        identical(
                          workout,
                          ref.read(activeSessionProvider).activeWorkout,
                        )) {
                      notifier.setObservation(
                        resolvedSetIndex,
                        outcome: result.outcome,
                        rir: result.rir,
                        note: result.note,
                        standard: result.standard,
                        equipment: result.equipment,
                      );
                    }
                  }
                  if (item == 'extra') {
                    notifier.appendExtraSet(resolvedSetIndex);
                  }
                  if (item == 'drops') await editDrops();
                  if (item == 'rest') notifier.restControl('toggle');
                  if (item == 'awake') {
                    setState(() => _awake = !_awake);
                    unawaited(_platform('awake', _awake));
                  }
                  if (item == 'blind') setState(() => _blind = !_blind);
                  if (item == 'copy') {
                    final prev = lastComparable();
                    if (prev != null) {
                      notifier.updateWeight(resolvedSetIndex, prev.weight);
                      notifier.updateReps(resolvedSetIndex, prev.completedReps);
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rpe',
                    child: Text(strings.performedRpe),
                  ),
                  PopupMenuItem(
                    value: 'details',
                    child: Text(
                      strings.isChinese
                          ? '本组详情 · 器械、余力、备注'
                          : 'Set details · equipment, RIR, notes',
                    ),
                  ),
                  PopupMenuItem(
                    value: 'drops',
                    child: Text(
                      strings.isChinese
                          ? '实做递减段（${currentSet.dropActuals.length}）'
                          : 'Performed drop segments (${currentSet.dropActuals.length})',
                    ),
                  ),
                  if (!widget.editingHistory)
                    PopupMenuItem(
                      value: 'extra',
                      child: Text(
                        strings.isChinese
                            ? '本堂临时加一组'
                            : 'Add an extra set today',
                      ),
                    ),
                  PopupMenuItem(
                    value: 'copy',
                    enabled: lastComparable() != null,
                    child: Text(
                      strings.isChinese
                          ? '同上一个已做组'
                          : 'Same as last completed set',
                    ),
                  ),
                  if (!widget.editingHistory)
                    CheckedPopupMenuItem(
                      value: 'rest',
                      checked: workout.autoRest,
                      child: Text(
                        strings.isChinese ? '自动休息' : 'Automatic rest',
                      ),
                    ),
                  if (!kIsWeb &&
                      {
                        TargetPlatform.android,
                        TargetPlatform.iOS,
                      }.contains(defaultTargetPlatform))
                    CheckedPopupMenuItem(
                      value: 'awake',
                      checked: _awake,
                      child: Text(
                        strings.isChinese ? '训练时常亮' : 'Keep screen awake',
                      ),
                    ),
                  CheckedPopupMenuItem(
                    value: 'blind',
                    checked: _blind,
                    child: Text(
                      strings.isChinese ? '先评分，再看目标' : 'Blind effort rating',
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              if (!allDone && !widget.editingHistory)
                Flexible(
                  child: TextButton(
                    onPressed: () => _confirmAndConclude(
                      strings: strings,
                      theme: fittinTheme,
                      notifier: notifier,
                    ),
                    child: Text(
                      strings.concludeWorkout,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              if (allDone || widget.editingHistory)
                Expanded(
                  flex: 3,
                  child: PremiumPrimaryButton(
                    label: sessionState.isLoading
                        ? strings.saving
                        : widget.editingHistory
                        ? strings.save
                        : strings.concludeWorkout,
                    icon: Icons.check_circle_outline_rounded,
                    loading: sessionState.isLoading,
                    onPressed: () => _confirmAndConclude(
                      strings: strings,
                      theme: fittinTheme,
                      notifier: notifier,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    if (MediaQuery.orientationOf(context) == Orientation.landscape &&
        MediaQuery.sizeOf(context).height < 560 &&
        !widget.editingHistory) {
      final zh = strings.isChinese;
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BackButton(),
                          Expanded(
                            child: Text(
                              currentExerciseName,
                              style: fittinTheme.displayStyle(
                                28,
                                fittinTheme.fg,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        strings.setPosition(
                          resolvedSetIndex + 1,
                          currentExercise.sets.length,
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => _editWeight(
                            strings,
                            theme: fittinTheme,
                            currentValue: displayWeight,
                            displayUnit: displayUnit,
                            onSubmit: (v) =>
                                notifier.updateWeightFromDisplayUnit(
                                  resolvedSetIndex,
                                  v,
                                  displayUnit: displayUnit,
                                ),
                          ),
                          child: Center(
                            child: FittedBox(
                              child: Text(
                                '${_formatDisplayWeight(displayWeight, displayUnit)} × ${currentSet.completedReps}',
                                style: fittinTheme.numStyle(68, fittinTheme.fg),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text('${zh ? '上次' : 'Last'}   $lastLabel'),
                      _SetProgressRail(
                        theme: fittinTheme,
                        strings: strings,
                        sets: currentExercise.sets,
                        activeIndex: resolvedSetIndex,
                        onSelect: notifier.selectSet,
                      ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 32),
                Expanded(
                  flex: 2,
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      if (workout.restEndsAt != null ||
                          workout.pausedRestSeconds != null)
                        _StudioRest(
                          workout: workout,
                          zh: zh,
                          onAction: notifier.restControl,
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            tooltip: strings.decreaseReps,
                            onPressed: () => notifier.updateReps(
                              resolvedSetIndex,
                              currentSet.completedReps - 1,
                            ),
                            icon: const Icon(Icons.remove),
                          ),
                          Text(zh ? '次数' : 'Reps'),
                          IconButton(
                            tooltip: strings.increaseReps,
                            onPressed: () => notifier.updateReps(
                              resolvedSetIndex,
                              currentSet.completedReps + 1,
                            ),
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => _editRpe(
                          strings,
                          theme: fittinTheme,
                          currentValue: currentSet.completedRpe,
                          onSubmit: (v) =>
                              notifier.updateCompletedRpe(resolvedSetIndex, v),
                        ),
                        child: Text('RPE  ${currentSet.completedRpe ?? '—'}'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 56),
                        ),
                        onPressed: recordSet,
                        child: Text(strings.logCurrentSet),
                      ),
                      TextButton(
                        onPressed: () => notifier.cancelSet(resolvedSetIndex),
                        child: Text(strings.skipCurrentSet),
                      ),
                      TextButton(
                        onPressed: () => _confirmAndConclude(
                          strings: strings,
                          theme: fittinTheme,
                          notifier: notifier,
                        ),
                        child: Text(strings.concludeWorkout),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return AbsorbPointer(absorbing: sessionState.isLoading, child: page);
  }

  Future<void> _confirmAndConclude({
    required AppStrings strings,
    required FittinTheme theme,
    required ActiveSessionNotifier notifier,
  }) async {
    if (widget.editingHistory) {
      final success = await notifier.concludeSession();
      if (!mounted) return;
      if (success) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ref.read(activeSessionProvider).errorMessage ??
                  strings.unableToConcludeWorkout,
            ),
          ),
        );
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.radius),
          side: BorderSide(color: theme.border),
        ),
        title: Text(
          strings.confirmConcludeWorkoutTitle,
          style: theme.displayStyle(22, theme.fg),
        ),
        content: Text(
          widget.freeTraining
              ? (strings.isChinese
                    ? '保存这次自由训练，当前训练计划和下一训练日保持不变。'
                    : 'Save this free session. Your plan and next training day stay unchanged.')
              : strings.confirmConcludeWorkoutMessage,
          style: theme.uiStyle(14, theme.fgDim).copyWith(height: 1.45),
        ),
        actions: [
          FittinBtn(
            theme,
            strings.cancel,
            size: 'sm',
            variant: 'secondary',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          FittinBtn(
            theme,
            strings.concludeWorkout,
            size: 'sm',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    final success = await notifier.concludeSession();
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.freeTraining
                ? (strings.isChinese
                      ? '自由训练已保存，计划进度未改变。'
                      : 'Free training saved. Plan progress unchanged.')
                : strings.workoutSaved,
          ),
        ),
      );
      Navigator.of(context).pop();
      return;
    }
    final latestState = ref.read(activeSessionProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          latestState.errorMessage ?? strings.unableToConcludeWorkout,
        ),
      ),
    );
  }

  String? _receipt;
  Timer? _receiptTimer;
  int _feedbackSequence = 0;
  Future<void> _handleCompleteSet(
    ActiveSessionNotifier notifier,
    int setIndex,
  ) async {
    final ticket = ++_feedbackSequence;
    final w = ref.read(activeSessionProvider).activeWorkout;
    if (w == null) return;
    final ex = w.exercises[w.currentExerciseIndex].identityAt(setIndex);
    final set = ex.sets[setIndex];
    if (set.isCompleted) return;
    HapticFeedback.selectionClick();
    notifier.completeSet(setIndex);
    unawaited(_completionController.forward(from: 0));
    if (!await notifier.latestDraftSaved ||
        !mounted ||
        ticket != _feedbackSequence ||
        !identical(ref.read(activeSessionProvider.notifier), notifier) ||
        !notifier.canUndoSet) {
      return;
    }
    final zh = AppStrings.of(context, ref).isChinese;
    final unit = ex.displayLoadUnit == LoadUnits.lbs
        ? LoadUnits.lbs
        : LoadUnits.kg;
    final load = convertWeight(set.weight, LoadUnits.kg, unit);
    setState(
      () => _receipt =
          '${zh ? "已记" : "Saved"} ${load.toStringAsFixed(load % 1 == 0 ? 0 : 1)} $unit × ${set.completedReps}',
    );
    _receiptTimer?.cancel();
    _receiptTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _receipt = null);
    });
  }

  Future<void> _openWeightTools({
    required bool dumbbell,
    required bool perHand,
    required String exerciseName,
    required double weight,
    required String unit,
    required void Function(double value, String unit) onApply,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ref.read(resolvedFittinThemeProvider).bg,
      builder: (_) => WeightToolsSheet(
        dumbbell: dumbbell,
        perHand: perHand,
        initialWeight: weight,
        initialUnit: unit,
        showApplyButton: true,
        exerciseName: exerciseName,
        onApply: onApply,
      ),
    );
  }

  Future<void> _openExerciseReplacement({
    required AppStrings strings,
    required FittinTheme theme,
    required String localeCode,
    required List<ExerciseCatalogItem> catalog,
    required WorkoutSessionState workout,
    required ActiveSessionNotifier notifier,
  }) async {
    final index = workout.currentExerciseIndex;
    if (!notifier.canReplaceExercise(index)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.replaceExerciseLocked)));
      return;
    }
    if (catalog.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.bg,
      builder: (sheetContext) => ExerciseCatalogSheet(
        theme: theme,
        strings: strings,
        localeCode: localeCode,
        items: catalog,
        selectedId: workout.exercises[index].exerciseId,
        onSelected: (replacement) {
          try {
            notifier.replaceExercise(index, replacement);
            Navigator.of(sheetContext).pop();
          } on StateError catch (error) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error.message.toString())));
          }
        },
      ),
    );
  }

  Future<void> _editWeight(
    AppStrings strings, {
    required FittinTheme theme,
    required double currentValue,
    required String displayUnit,
    required ValueChanged<double> onSubmit,
  }) async {
    final original = ref.read(activeSessionProvider).activeWorkout;
    final owner = ref.read(activeSessionProvider.notifier);
    final initial = _formatWeightValue(currentValue);
    var text = initial;
    bool stillEditing() =>
        mounted &&
        identical(ref.read(activeSessionProvider.notifier), owner) &&
        identical(ref.read(activeSessionProvider).activeWorkout, original);
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, update) {
          final n = double.tryParse(text.trim().replaceAll(',', '.'));
          final valid = n != null && n.isFinite && n >= 0;
          final unusuallyHeavy =
              valid && convertWeight(n, displayUnit, LoadUnits.kg) >= 1000;
          return AlertDialog(
            backgroundColor: theme.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(theme.radius),
              side: BorderSide(color: theme.border),
            ),
            title: Text(
              strings.enterWeight,
              style: theme.displayStyle(22, theme.fg),
            ),
            content: TextFormField(
              initialValue: initial,
              autofocus: true,
              onChanged: (s) => update(() => text = s),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: strings.weightLabel,
                suffixText: displayUnit == LoadUnits.kg ? 'kg' : 'lb',
                errorText: valid || text.isEmpty
                    ? null
                    : strings.enterValidLoad,
                helperMaxLines: 3,
                helperText: unusuallyHeavy
                    ? (strings.isChinese
                          ? '这个重量很大，请检查小数点和单位。'
                          : 'Unusually heavy. Check the decimal point and unit.')
                    : null,
              ),
            ),
            actions: [
              FittinBtn(
                theme,
                strings.cancel,
                size: 'sm',
                variant: 'secondary',
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
              FittinBtn(
                theme,
                unusuallyHeavy
                    ? (strings.isChinese ? '确认使用这个重量' : 'Use this weight')
                    : strings.saveChanges,
                size: 'sm',
                onPressed: !valid
                    ? null
                    : () => Navigator.pop(dialogContext, n),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && stillEditing()) {
      onSubmit(result);
    }
  }

  Future<void> _editRpe(
    AppStrings strings, {
    required FittinTheme theme,
    required double? currentValue,
    required ValueChanged<double?> onSubmit,
  }) async {
    final picked = await showModalBottomSheet<double>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.performedRpe,
                style: theme.displayStyle(24, theme.fg),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var half = 12; half <= 20; half++)
                    ChoiceChip(
                      label: Text(_formatWeightValue(half / 2)),
                      selected: currentValue == half / 2,
                      onSelected: (_) => Navigator.pop(ctx, half / 2),
                    ),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, -1.0),
                child: Text(strings.clearValue),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && picked != null) onSubmit(picked < 0 ? null : picked);
  }
}

String _localizedWorkoutName(
  PlanTemplate? template,
  WorkoutSessionState workout,
  AppLocale locale,
) {
  if (template == null) return workout.workoutName;
  try {
    return localizedWorkoutName(
      template.findWorkoutById(workout.workoutId),
      locale,
    );
  } on StateError {
    return workout.workoutName;
  }
}

String _buildWorkoutContextTitle({
  required AppStrings strings,
  required WorkoutSessionState workout,
  required String displayName,
  required String currentStageId,
}) {
  final dayMatch = RegExp(r'(\d+)').firstMatch(workout.dayLabel);
  final stageWeekMatch = RegExp(
    r'week[-_]?(\d+)',
    caseSensitive: false,
  ).firstMatch(currentStageId);
  return strings.workoutContextTitle(
    displayName,
    week: int.tryParse(stageWeekMatch?.group(1) ?? ''),
    day: int.tryParse(dayMatch?.group(1) ?? ''),
  );
}

int _resolveCurrentSetIndex(ExerciseSessionState exercise) {
  if (exercise.sets.isEmpty) {
    return 0;
  }
  final saved = exercise.currentSetIndex;
  if (saved >= 0 && saved < exercise.sets.length) {
    return saved;
  }
  final firstIncomplete = exercise.sets.indexWhere((set) => !set.isCompleted);
  return firstIncomplete == -1 ? exercise.sets.length - 1 : firstIncomplete;
}

bool _supportsUnitToggle(String unit) {
  return unit == LoadUnits.kg || unit == LoadUnits.lbs;
}

String _formatDisplayWeight(double value, String unit) {
  final formatted = _formatWeightValue(value);
  return '$formatted ${unit == LoadUnits.kg ? 'kg' : 'lb'}';
}

String _formatWeightValue(double value) {
  if (value.truncateToDouble() == value) {
    return value.toStringAsFixed(0);
  }
  if ((value * 10).roundToDouble() / 10 == value) {
    return value.toStringAsFixed(1);
  }
  return value.toStringAsFixed(2);
}

String _targetSummary(
  AppStrings strings,
  SessionSetState set,
  double displayTargetWeight,
  String displayUnit,
) {
  final reps = set.isAmrap ? '${set.targetReps}+' : '${set.targetReps}';
  final rpe = set.targetRpe == null
      ? ''
      : ' · RPE ${set.targetRpe!.toStringAsFixed(set.targetRpe!.truncateToDouble() == set.targetRpe ? 0 : 1)}';
  return '${_formatDisplayWeight(displayTargetWeight, displayUnit)} · $reps$rpe';
}

class _SessionHeader extends StatelessWidget {
  const _SessionHeader({
    required this.theme,
    required this.strings,
    required this.workoutTitle,
    required this.exerciseName,
    required this.tier,
    required this.setIndex,
    required this.totalSets,
    required this.displayUnit,
    required this.canSwitchUnit,
    required this.onToggleUnit,
    required this.onOpenTools,
    required this.exercises,
    required this.activeExerciseIndex,
    required this.localizedExercise,
    required this.onSelectExercise,
    required this.onReplaceExercise,
  });

  final FittinTheme theme;
  final AppStrings strings;
  final String workoutTitle;
  final String exerciseName;
  final String tier;
  final int setIndex;
  final int totalSets;
  final String displayUnit;
  final bool canSwitchUnit;
  final VoidCallback onToggleUnit;
  final VoidCallback onOpenTools;
  final List<ExerciseSessionState> exercises;
  final int activeExerciseIndex;
  final String Function(ExerciseSessionState) localizedExercise;
  final ValueChanged<int> onSelectExercise;
  final VoidCallback onReplaceExercise;

  @override
  Widget build(BuildContext context) {
    Widget titleBlock({required bool compact}) => Column(
      key: const ValueKey('session-header-title'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittinEyebrow(theme, workoutTitle),
        const SizedBox(height: 3),
        Text(
          exerciseName,
          maxLines: compact ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: theme.displayStyle(24, theme.fg).copyWith(height: 1),
        ),
        const SizedBox(height: 4),
        Text(
          strings.sessionHeaderSetProgress(tier, setIndex + 1, totalSets),
          style: theme.uiStyle(11, theme.fgMuted, FontWeight.w600),
        ),
      ],
    );

    Widget controls() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canSwitchUnit)
          _HeaderTextButton(
            theme: theme,
            key: const ValueKey('session-unit-toggle'),
            label: displayUnit == LoadUnits.kg ? 'KG' : 'LB',
            tooltip: strings.switchWeightUnit(
              displayUnit == LoadUnits.kg ? 'KG' : 'LB',
            ),
            onTap: onToggleUnit,
          ),
        if (canSwitchUnit) const SizedBox(width: 6),
        _HeaderIconButton(
          theme: theme,
          key: const ValueKey('session-weight-tools'),
          icon: Icons.calculate_outlined,
          tooltip: strings.weightTools,
          onTap: onOpenTools,
        ),
        const SizedBox(width: 6),
        _ExerciseSwitchMenu(
          theme: theme,
          strings: strings,
          exercises: exercises,
          activeIndex: activeExerciseIndex,
          localizedExercise: localizedExercise,
          onSelect: onSelectExercise,
          onReplaceCurrent: onReplaceExercise,
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 320) {
          return Column(
            key: const ValueKey('session-header-compact'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DashboardBackButton(theme: theme),
                  const Spacer(),
                  controls(),
                ],
              ),
              const SizedBox(height: 8),
              titleBlock(compact: true),
            ],
          );
        }

        return Row(
          key: const ValueKey('session-header-wide'),
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            DashboardBackButton(theme: theme),
            const SizedBox(width: 8),
            Expanded(child: titleBlock(compact: false)),
            controls(),
          ],
        );
      },
    );
  }
}

class _HeaderTextButton extends StatelessWidget {
  const _HeaderTextButton({
    super.key,
    required this.theme,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final FittinTheme theme;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    super.key,
    required this.theme,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final FittinTheme theme;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.border),
          ),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}

class _SetProgressRail extends StatelessWidget {
  const _SetProgressRail({
    required this.theme,
    required this.strings,
    required this.sets,
    required this.activeIndex,
    required this.onSelect,
  });

  final AppStrings strings;
  final FittinTheme theme;
  final List<SessionSetState> sets;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          for (var index = 0; index < sets.length; index++) ...[
            Expanded(
              child: Semantics(
                button: true,
                label: strings.setProgressSemantics(
                  index + 1,
                  sets.length,
                  isCompleted: sets[index].isCompleted,
                  isSkipped: sets[index].isSkipped,
                  isCurrent: index == activeIndex,
                ),
                child: InkWell(
                  key: ValueKey('session-set-progress-$index'),
                  onTap: () => onSelect(index),
                  borderRadius: BorderRadius.circular(99),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: sets[index].isCompleted
                            ? theme.setCompleted
                            : sets[index].isSkipped
                            ? theme.setSkipped
                            : index == activeIndex
                            ? theme.setCurrent
                            : theme.setUpcoming,
                        border: index == activeIndex
                            ? Border.all(color: theme.focusRing)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (index != sets.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class _TraditionalSetLogger extends StatelessWidget {
  const _TraditionalSetLogger({
    required this.theme,
    required this.strings,
    required this.setIndex,
    required this.totalSets,
    required this.currentSet,
    required this.displayWeight,
    required this.displayTargetWeight,
    required this.displayUnit,
    required this.step,
    required this.plateBreakdown,
    this.plateCue,
    this.equipmentPreview,
    required this.completionController,
    required this.onDecreaseReps,
    required this.onIncreaseReps,
    required this.onDecreaseWeight,
    required this.onIncreaseWeight,
    required this.onEditWeight,
    required this.onEditRpe,
    required this.onComplete,
    required this.onCancel,
  });

  final AppStrings strings;
  final FittinTheme theme;
  final int setIndex;
  final int totalSets;
  final SessionSetState currentSet;
  final double displayWeight;
  final double displayTargetWeight;
  final String displayUnit;
  final double step;
  final PlateBreakdownResult? plateBreakdown;
  final String? plateCue;
  final Widget? equipmentPreview;
  final AnimationController completionController;
  final VoidCallback? onDecreaseReps;
  final VoidCallback onIncreaseReps;
  final VoidCallback onDecreaseWeight;
  final VoidCallback onIncreaseWeight;
  final VoidCallback onEditWeight;
  final VoidCallback onEditRpe;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final materialTheme = Theme.of(context);
    return DashboardSurfaceCard(
      key: const ValueKey('traditional-set-logger'),
      highlight: true,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                strings.setPosition(setIndex + 1, totalSets),
                style: materialTheme.textTheme.labelMedium?.copyWith(
                  color: theme.fgDim,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Text(
                _targetSummary(
                  strings,
                  currentSet,
                  displayTargetWeight,
                  displayUnit,
                ),
                style: materialTheme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CardMetric(
                  theme: theme,
                  label: strings.completedRepsLabel,
                  value: '${currentSet.completedReps}',
                  onDecrease: onDecreaseReps,
                  onIncrease: onIncreaseReps,
                  decreaseTooltip: strings.decreaseReps,
                  increaseTooltip: strings.increaseReps,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  key: const ValueKey('current-weight-editor'),
                  onTap: onEditWeight,
                  borderRadius: BorderRadius.circular(20),
                  child: _CardMetric(
                    theme: theme,
                    label: displayUnit == LoadUnits.kg ? 'KG' : 'LB',
                    value: _formatWeightValue(displayWeight),
                    onDecrease: onDecreaseWeight,
                    onIncrease: onIncreaseWeight,
                    decreaseTooltip: strings.decreaseWeight,
                    increaseTooltip: strings.increaseWeight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            key: const ValueKey('current-rpe-editor'),
            onTap: onEditRpe,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: theme.surface,
              ),
              child: Row(
                children: [
                  Text(
                    strings.performedRpe,
                    style: materialTheme.textTheme.labelSmall?.copyWith(
                      color: theme.fgMuted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${currentSet.completedRpe ?? '—'}',
                    style: materialTheme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (equipmentPreview != null) ...[
            const Spacer(),
            SizedBox(height: 70, child: equipmentPreview),
          ] else if (plateBreakdown != null) ...[
            const Spacer(),
            _BarbellGraphic(
              breakdown: plateBreakdown!,
              cue: plateCue,
              strings: strings,
              height: 58,
            ),
          ] else
            const Spacer(),
          SizedBox(
            height: 58,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.center,
                  child: _AnimatedCheckButton(
                    theme: theme,
                    key: const ValueKey('complete-current-set'),
                    controller: completionController,
                    onTap: onComplete,
                    size: 58,
                    semanticLabel: strings.logCurrentSet,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton.filledTonal(
                    key: const ValueKey('cancel-current-set'),
                    tooltip: strings.skipCurrentSet,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: theme.dangerSubtle,
                      foregroundColor: theme.danger,
                    ),
                    onPressed: onCancel,
                    icon: const Icon(Icons.redo_rounded),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardSetStack extends StatefulWidget {
  const _CardSetStack({
    required this.theme,
    required this.strings,
    required this.setIndex,
    required this.totalSets,
    required this.currentSet,
    required this.lastLabel,
    required this.upcomingSets,
    required this.displayWeight,
    required this.displayTargetWeight,
    required this.displayUnit,
    required this.step,
    required this.plateBreakdown,
    this.plateCue,
    this.equipmentPreview,
    required this.completionController,
    required this.onDecreaseReps,
    required this.onEditReps,
    required this.onIncreaseReps,
    required this.onDecreaseWeight,
    required this.onIncreaseWeight,
    required this.onEditWeight,
    required this.onEditRpe,
    required this.onComplete,
    required this.onCancel,
    required this.onPreviousSet,
    required this.onNextSet,
  });

  final FittinTheme theme;
  final AppStrings strings;
  final int setIndex;
  final int totalSets;
  final SessionSetState currentSet;
  final String lastLabel;
  final List<SessionSetState> upcomingSets;
  final double displayWeight;
  final double displayTargetWeight;
  final String displayUnit;
  final double step;
  final PlateBreakdownResult? plateBreakdown;
  final String? plateCue;
  final Widget? equipmentPreview;
  final AnimationController completionController;
  final VoidCallback? onDecreaseReps;
  final VoidCallback onEditReps;
  final VoidCallback onIncreaseReps;
  final VoidCallback onDecreaseWeight;
  final VoidCallback onIncreaseWeight;
  final VoidCallback onEditWeight;
  final VoidCallback onEditRpe;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback? onPreviousSet;
  final VoidCallback? onNextSet;

  @override
  State<_CardSetStack> createState() => _CardSetStackState();
}

class _CardSetStackState extends State<_CardSetStack> {
  static const _commitDistance = 56.0;
  static const _commitVelocity = 700.0;
  static const _axisLockDistance = 18.0;
  static const _axisDominance = 1.15;
  static const _flyOutDuration = Duration(milliseconds: 140);
  Offset _dragOffset = Offset.zero;
  _CardDragAxis? _dragAxis;
  Duration? _pointerDownAt;
  Duration? _pointerUpAt;
  Offset? _pointerDownPosition;
  Offset? _pointerUpPosition;
  bool _animate = false;
  bool _committing = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final zh = w.strings.isChinese;
    final t = w.theme;
    Widget number(String value, VoidCallback? tap, {Key? key}) => Expanded(
      child: InkWell(
        key: key,
        onTap: tap,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: t.numStyle(54, t.fg)),
          ),
        ),
      ),
    );
    Widget step(String tip, IconData icon, VoidCallback? action) => IconButton(
      tooltip: tip,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Icon(icon),
      onPressed: action,
    );
    final input = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                w.strings.setPosition(w.setIndex + 1, w.totalSets),
                style: t.uiStyle(13, t.accent, FontWeight.bold),
              ),
            ),
            Text(
              w.currentSet.isCompleted
                  ? (zh ? '已记' : 'Logged')
                  : w.currentSet.isSkipped
                  ? (zh ? '已跳过' : 'Skipped')
                  : (zh ? '待记录' : 'Pending'),
              style: t.uiStyle(13, t.fgDim),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${zh ? '上次' : 'Last'}    ${w.lastLabel}',
            style: t.uiStyle(14, t.fgDim),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${zh ? '计划' : 'Target'}    ${_formatDisplayWeight(w.displayTargetWeight, w.displayUnit)} × ${w.currentSet.targetReps}${w.currentSet.isAmrap ? '+' : ''}',
            style: t.uiStyle(15, t.fg),
          ),
        ),
        const Divider(),
        Row(
          children: [
            step(w.strings.decreaseWeight, Icons.remove, w.onDecreaseWeight),
            number(
              _formatDisplayWeight(w.displayWeight, w.displayUnit),
              w.onEditWeight,
              key: const ValueKey('current-weight-editor'),
            ),
            step(w.strings.increaseWeight, Icons.add, w.onIncreaseWeight),
          ],
        ),
        Row(
          children: [
            step(w.strings.decreaseReps, Icons.remove, w.onDecreaseReps),
            number(
              '${w.currentSet.completedReps}  ${zh ? '次' : 'reps'}',
              w.onEditReps,
              key: const ValueKey('current-reps-editor'),
            ),
            step(w.strings.increaseReps, Icons.add, w.onIncreaseReps),
          ],
        ),
        const Divider(),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('current-rpe-editor'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: w.onEditRpe,
            child: Text('RPE   ${w.currentSet.completedRpe ?? '—'}'),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxHeight < 360 ||
            MediaQuery.textScalerOf(context).scale(16) > 21;
        final stage = Column(
          children: [
            Expanded(
              key: const ValueKey('active-card-flex-stage'),
              child: compact
                  ? SingleChildScrollView(
                      child: Column(
                        children: [
                          input,
                          if (w.equipmentPreview != null)
                            SizedBox(height: 92, child: w.equipmentPreview)
                          else if (w.plateBreakdown != null)
                            _BarbellGraphic(
                              breakdown: w.plateBreakdown!,
                              cue: w.plateCue,
                              strings: w.strings,
                              height: 92,
                            ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        input,
                        Expanded(
                          child:
                              w.equipmentPreview ??
                              (w.plateBreakdown == null
                                  ? const SizedBox.shrink()
                                  : Center(
                                      child: _BarbellGraphic(
                                        breakdown: w.plateBreakdown!,
                                        cue: w.plateCue,
                                        strings: w.strings,
                                        height: 155,
                                      ),
                                    )),
                        ),
                      ],
                    ),
            ),
            Text(w.strings.cardGestureHint, style: t.uiStyle(11, t.fgDim)),
            const SizedBox(height: 4),
            Row(
              children: [
                SizedBox(
                  width: 48,
                  child: IconButton(
                    tooltip: w.strings.previousSetAction,
                    onPressed: w.onPreviousSet,
                    icon: const Icon(Icons.chevron_left),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('complete-current-set'),
                    style: FilledButton.styleFrom(
                      backgroundColor: t.accent,
                      foregroundColor: t.accentInk,
                      minimumSize: const Size(0, 56),
                    ),
                    onPressed: w.onComplete,
                    child: Text(
                      w.strings.logCurrentSet,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: IconButton(
                    tooltip: w.strings.nextSetAction,
                    onPressed: w.onNextSet,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const ValueKey('cancel-current-set'),
                onPressed: w.onCancel,
                child: Text(w.strings.skipCurrentSet),
              ),
            ),
          ],
        );
        return Listener(
          onPointerDown: _trackPointerDown,
          onPointerUp: _trackPointerUp,
          child: Semantics(
            label: w.strings.currentSetGestureSemantics(w.setIndex + 1),
            child: GestureDetector(
              key: const ValueKey('active-set-card'),
              behavior: HitTestBehavior.opaque,
              onPanStart: _startDrag,
              onPanUpdate: _updateDrag,
              onPanEnd: _resolveDrag,
              onPanCancel: _resetDrag,
              child: AnimatedContainer(
                duration: _animate
                    ? const Duration(milliseconds: 90)
                    : Duration.zero,
                transform: Matrix4.translationValues(
                  _dragOffset.dx.clamp(-8, 8).toDouble(),
                  _dragOffset.dy.clamp(-8, 8).toDouble(),
                  0,
                ),
                child: stage,
              ),
            ),
          ),
        );
      },
    );
  }

  void _startDrag(DragStartDetails _) {
    setState(() {
      _animate = false;
    });
  }

  void _updateDrag(DragUpdateDetails details) {
    final candidate = _dragOffset + details.delta;
    final axis = _dragAxis ?? _dominantAxis(candidate, _axisLockDistance);
    setState(() {
      _animate = false;
      _dragAxis = axis;
      _dragOffset = switch (axis) {
        _CardDragAxis.horizontal => Offset(candidate.dx, 0),
        _CardDragAxis.vertical => Offset(0, candidate.dy),
        null => candidate,
      };
    });
  }

  Future<void> _resolveDrag(DragEndDetails details) async {
    final recognizerVelocity = details.velocity.pixelsPerSecond;
    final trackedVelocity = _trackedVelocity();
    final velocity = Offset(
      trackedVelocity.dx.abs() > recognizerVelocity.dx.abs()
          ? trackedVelocity.dx
          : recognizerVelocity.dx,
      trackedVelocity.dy.abs() > recognizerVelocity.dy.abs()
          ? trackedVelocity.dy
          : recognizerVelocity.dy,
    );
    final distanceAxis = _dominantAxis(_dragOffset, 0);
    final velocityAxis = _dominantAxis(velocity, _commitVelocity);
    final axis = _dragAxis ?? velocityAxis ?? distanceAxis;
    if (axis == null) {
      _resetDrag();
      return;
    }
    final distance = axis == _CardDragAxis.horizontal
        ? _dragOffset.dx
        : _dragOffset.dy;
    final axisVelocity = axis == _CardDragAxis.horizontal
        ? velocity.dx
        : velocity.dy;
    final commits =
        distance.abs() >= _commitDistance ||
        axisVelocity.abs() >= _commitVelocity;
    final directionValue = distance.abs() >= _commitDistance
        ? distance
        : axisVelocity;
    final action = switch (axis) {
      _CardDragAxis.horizontal =>
        directionValue < 0 ? widget.onNextSet : widget.onPreviousSet,
      _CardDragAxis.vertical =>
        directionValue < 0 ? widget.onComplete : widget.onCancel,
    };
    if (!commits || action == null) {
      _resetDrag();
      return;
    }
    final direction = axis == _CardDragAxis.horizontal
        ? Offset(directionValue.sign, 0)
        : Offset(0, directionValue.sign);
    final screenSize = MediaQuery.sizeOf(context);
    setState(() {
      _committing = true;
      _animate = true;
      _dragOffset = Offset(
        direction.dx * screenSize.width * 1.25,
        direction.dy * screenSize.height,
      );
    });
    action();
    await Future<void>.delayed(_flyOutDuration);
    if (!mounted) return;
    setState(() {
      _dragOffset = Offset.zero;
      _dragAxis = null;
      _clearPointerTracking();
      _animate = false;
      _committing = false;
    });
  }

  Offset _trackedVelocity() {
    final startedAt = _pointerDownAt;
    final endedAt = _pointerUpAt;
    final startPosition = _pointerDownPosition;
    final endPosition = _pointerUpPosition;
    if (startedAt == null ||
        endedAt == null ||
        startPosition == null ||
        endPosition == null) {
      return Offset.zero;
    }
    final elapsedMicros = (endedAt - startedAt).inMicroseconds;
    if (elapsedMicros <= 0) {
      return Offset.zero;
    }
    final elapsedSeconds = elapsedMicros / Duration.microsecondsPerSecond;
    return (endPosition - startPosition) / elapsedSeconds;
  }

  void _trackPointerDown(PointerDownEvent event) {
    if (_committing) {
      return;
    }
    _pointerDownAt = event.timeStamp;
    _pointerUpAt = null;
    _pointerDownPosition = event.position;
    _pointerUpPosition = null;
  }

  void _trackPointerUp(PointerUpEvent event) {
    _pointerUpAt = event.timeStamp;
    _pointerUpPosition = event.position;
  }

  void _clearPointerTracking() {
    _pointerDownAt = null;
    _pointerUpAt = null;
    _pointerDownPosition = null;
    _pointerUpPosition = null;
  }

  _CardDragAxis? _dominantAxis(Offset value, double minimumMagnitude) {
    final horizontal = value.dx.abs();
    final vertical = value.dy.abs();
    if (horizontal < minimumMagnitude && vertical < minimumMagnitude) {
      return null;
    }
    if (horizontal > vertical * _axisDominance) {
      return _CardDragAxis.horizontal;
    }
    if (vertical > horizontal * _axisDominance) {
      return _CardDragAxis.vertical;
    }
    return null;
  }

  void _resetDrag() {
    setState(() {
      _animate = true;
      _dragOffset = Offset.zero;
      _dragAxis = null;
      _clearPointerTracking();
    });
  }
}

enum _CardDragAxis { horizontal, vertical }

class _CardMetric extends StatelessWidget {
  const _CardMetric({
    required this.theme,
    required this.label,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
    required this.decreaseTooltip,
    required this.increaseTooltip,
  });

  final String label;
  final FittinTheme theme;
  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;
  final String decreaseTooltip;
  final String increaseTooltip;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onDecrease,
            tooltip: decreaseTooltip,
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: theme
                      .displayStyle(28, theme.fg)
                      .copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.5,
                        height: 1,
                      ),
                ),
                Text(
                  label,
                  style: theme
                      .uiStyle(10, theme.fgMuted, FontWeight.w800)
                      .copyWith(height: 1),
                ),
              ],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onIncrease,
            tooltip: increaseTooltip,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _BarbellGraphic extends StatelessWidget {
  const _BarbellGraphic({
    required this.breakdown,
    required this.strings,
    this.height = 110,
    this.cue,
  });
  final PlateBreakdownResult breakdown;
  final String? cue;
  final AppStrings strings;
  final double height;
  @override
  Widget build(BuildContext context) {
    final detail = breakdown.platesPerSide
        .map((p) => '${_formatWeightValue(p.weight)} × ${p.count}')
        .join(' + ');
    final caption = strings.perSidePlateLoading(
      detail,
      breakdown.unit == LoadUnits.kg ? 'kg' : 'lb',
      isBarOnly: detail.isEmpty,
    );
    return SizedBox(
      key: const ValueKey('barbell-plate-graphic'),
      height: height,
      child: LayoutBuilder(
        builder: (_, box) {
          final cap = box.maxHeight >= 40;
          return Column(
            children: [
              Expanded(
                child: StrengthHardware(
                  load: breakdown,
                  zh: strings.isChinese,
                  height: height,
                  description: [
                    strings.barbellPlateSemantics(caption),
                    if (cue != null) cue!,
                  ].join(' '),
                ),
              ),
              if (cap)
                Text(
                  cue ?? caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AnimatedCheckButton extends StatelessWidget {
  const _AnimatedCheckButton({
    super.key,
    required this.theme,
    required this.controller,
    required this.onTap,
    required this.semanticLabel,
    this.size = 74,
  });

  final AnimationController controller;
  final FittinTheme theme;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scale = Tween<double>(
      begin: 1,
      end: 1.16,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutBack));
    final glow = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOut));
    return Semantics(
      button: true,
      label: semanticLabel,
      onTap: onTap,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: onTap,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            return Transform.scale(
              scale: scale.value,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: Color.lerp(theme.surface, theme.accentDim, glow.value),
                  border: Border.all(color: theme.borderHi),
                  boxShadow: [
                    BoxShadow(
                      color: theme.accent.withValues(
                        alpha: 0.08 + glow.value * 0.24,
                      ),
                      blurRadius: 26,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: size * 0.43,
                  color: theme.accent,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ExerciseSwitchMenu extends StatelessWidget {
  const _ExerciseSwitchMenu({
    required this.theme,
    required this.strings,
    required this.exercises,
    required this.activeIndex,
    required this.localizedExercise,
    required this.onSelect,
    required this.onReplaceCurrent,
  });

  final AppStrings strings;
  final FittinTheme theme;
  final List<ExerciseSessionState> exercises;
  final int activeIndex;
  final String Function(ExerciseSessionState) localizedExercise;
  final ValueChanged<int> onSelect;
  final VoidCallback onReplaceCurrent;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: theme.surfaceSolid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          elevation: 24,
        ),
      ),
      child: PopupMenuButton<int>(
        key: const ValueKey('switch-exercise'),
        tooltip: strings.switchExercise,
        onSelected: (value) {
          if (value == -1) {
            onReplaceCurrent();
          } else {
            onSelect(value);
          }
        },
        offset: const Offset(0, 54),
        itemBuilder: (context) => [
          PopupMenuItem<int>(
            value: -1,
            child: Row(
              children: [
                Icon(Icons.find_replace_rounded, color: theme.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.replaceExercise,
                    style: theme.uiStyle(14, theme.fg, FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
          for (var i = 0; i < exercises.length; i++)
            PopupMenuItem<int>(
              value: i,
              child: _ExerciseMenuItem(
                strings: strings,
                active: i == activeIndex,
                tier: exercises[i].tier,
                name: localizedExercise(exercises[i]),
                completed: exercises[i].sets
                    .where((set) => set.isCompleted)
                    .length,
                total: exercises[i].sets.length,
              ),
            ),
        ],
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: theme.surface,
            border: Border.all(color: theme.border),
          ),
          child: const Icon(Icons.swap_vert_rounded),
        ),
      ),
    );
  }
}

class _ExerciseMenuItem extends StatelessWidget {
  const _ExerciseMenuItem({
    required this.strings,
    required this.active,
    required this.tier,
    required this.name,
    required this.completed,
    required this.total,
  });

  final AppStrings strings;
  final bool active;
  final String tier;
  final String name;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: strings.exerciseMenuItemSemantics(
        tier: tier,
        name: name,
        completed: completed,
        total: total,
        isActive: active,
      ),
      child: ExcludeSemantics(
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: active
                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                    : theme.colorScheme.surfaceContainerHighest,
              ),
              child: Text(
                '$completed/$total',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$tier $name',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            if (active) const Icon(Icons.check_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _StudioRest extends StatefulWidget {
  const _StudioRest({
    required this.workout,
    required this.zh,
    required this.onAction,
  });
  final WorkoutSessionState workout;
  final bool zh;
  final ValueChanged<String> onAction;
  @override
  State<_StudioRest> createState() => _StudioRestState();
}

class _StudioRestState extends State<_StudioRest> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final seconds =
        w.pausedRestSeconds ??
        ((w.restEndsAt?.difference(DateTime.now()).inMilliseconds ?? 0) / 1000)
            .ceil()
            .clamp(0, 86400);
    return Row(
      children: [
        Expanded(
          child: Text(
            '${widget.zh ? '休息' : 'Rest'}  ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
          ),
        ),
        IconButton(
          tooltip: widget.zh ? '暂停或继续' : 'Pause or resume',
          onPressed: () =>
              widget.onAction(w.pausedRestSeconds == null ? 'pause' : 'resume'),
          icon: Icon(
            w.pausedRestSeconds == null ? Icons.pause : Icons.play_arrow,
          ),
        ),
        IconButton(
          tooltip: widget.zh ? '减少15秒' : 'Subtract 15 seconds',
          onPressed: () => widget.onAction('subtract'),
          icon: const Icon(Icons.remove),
        ),
        TextButton(
          onPressed: () => widget.onAction('add'),
          child: const Text('+15 s'),
        ),
        IconButton(
          tooltip: widget.zh ? '结束休息' : 'End rest',
          onPressed: () => widget.onAction('end'),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }
}
