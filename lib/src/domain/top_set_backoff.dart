import 'models/training_state.dart';

/// The snapshot belongs to the workout, not to the live template. Only this
/// named, versioned rule is supported. No user expression is evaluated.
double? backoffFor(WorkoutSessionState w, ExerciseSessionState e, int index) {
  final day = w.prescription?['workout'];
  if (index != 0 ||
      e.isSubstituted ||
      day is! Map ||
      day['exercises'] is! List) {
    return null;
  }
  final set = e.sets[index];
  if (set.weight <= 0 ||
      set.completedRpe == null ||
      set.effortSource != 'self' ||
      set.outcome != null ||
      set.technicalStandard == 'not-met') {
    return null;
  }
  final ex = (day['exercises'] as List)
      .whereType<Map>()
      .where((v) => v['id'] == e.id)
      .firstOrNull;
  if (ex == null || ex['stages'] is! List) return null;
  final stage = (ex['stages'] as List)
      .whereType<Map>()
      .where((v) => v['id'] == e.stageId)
      .firstOrNull;
  final config = stage?['engineConfig'];
  if (config is! Map || config['topSetBackoff'] != '88-90/v1') return null;
  final increment = ex['roundingIncrement'];
  if (increment is! num || !increment.isFinite || increment <= 0) return null;
  return (set.weight * (set.completedRpe! >= 9 ? 0.88 : 0.90) / increment)
          .round() *
      increment.toDouble();
}
