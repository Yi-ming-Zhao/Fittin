import 'models/workout_log.dart';

/// Inclusive local calendar dates: even across a daylight-saving transition,
/// 7 days means 7 dates, not 168 elapsed hours.
DateTime calendarShift(DateTime local, int days) =>
    DateTime(local.year, local.month, local.day + days);

class StrengthReviewPeriod {
  StrengthReviewPeriod(DateTime end, this.days)
    : end = calendarShift(end, 0),
      start = calendarShift(end, 1 - days) {
    if (days < 1) throw ArgumentError.value(days);
  }
  final DateTime start, end;
  final int days;
  StrengthReviewPeriod get previous =>
      StrengthReviewPeriod(calendarShift(start, -1), days);
  bool contains(DateTime time) {
    final t = time.toLocal();
    return !t.isBefore(start) && t.isBefore(calendarShift(end, 1));
  }
}

typedef ReviewSet = ({
  WorkoutLog workout,
  ExerciseLog exercise,
  SetLog set,
  int number,
});

typedef ReviewCondition = ({String exercise, String equipment});
ReviewCondition conditionOf(ReviewSet row) => (
  exercise: row.exercise.exerciseDefinitionId.isNotEmpty
      ? row.exercise.exerciseDefinitionId
      : row.exercise.exerciseId,
  equipment: row.set.equipmentContext,
);

/// A temporary, explicitly supplied measured maximum, never a training max
/// or a retrospectively inferred estimate. Exclusions keep their source row.
class RelativeIntensityReview {
  RelativeIntensityReview(
    Iterable<ReviewSet> rows,
    ReviewCondition condition,
    double maxKg,
    double cutoff,
  ) {
    if (!maxKg.isFinite ||
        maxKg <= 0 ||
        !cutoff.isFinite ||
        cutoff < 0 ||
        cutoff > 100) {
      throw ArgumentError('Invalid reference load or threshold');
    }
    for (final row in rows.where((r) => conditionOf(r) == condition)) {
      final s = row.set;
      final pct = 100 * s.weight / maxKg;
      if (!s.comparableRecord ||
          s.dropActuals.isNotEmpty ||
          !pct.isFinite ||
          pct <= 0) {
        excluded.add(row);
        continue;
      }
      if (pct >= cutoff) {
        highReps += s.completedReps;
        above.add(row);
      }
      if (pct >= 100) {
        excluded.add(row);
        continue;
      }
      inol += s.completedReps / (100 - pct);
      included.add(row);
    }
  }
  final included = <ReviewSet>[],
      excluded = <ReviewSet>[],
      above = <ReviewSet>[];
  int highReps = 0;
  double inol = 0;
}

class StrengthReviewMeasures {
  StrengthReviewMeasures(List<WorkoutLog> workouts)
    : sources = [
        for (final w in workouts)
          for (final e in w.exercises)
            for (final (i, s) in e.sets.indexed)
              if (s.countsAsWork)
                (workout: w, exercise: e, set: s, number: i + 1),
      ];
  final List<ReviewSet> sources;
  // In older logs provenance can be unknown: do not promote targets or a
  // historical auto-fill to a reported effort. RIR is an explicit input.
  static bool hasScore(SetLog s) =>
      s.repsInReserve != null ||
      (s.effortSource == 'self' && s.completedRpe != null);
  static bool hard(SetLog s) => s.repsInReserve != null
      ? s.repsInReserve! <= 2
      : s.effortSource == 'self' && (s.completedRpe ?? 0) >= 8;
  Iterable<ReviewSet> get rated => sources.where((r) => hasScore(r.set));
  Iterable<ReviewSet> get hardSets => sources.where((r) => hard(r.set));
  double get volume => sources.fold(0.0, (n, r) => n + r.set.volumeKg);
}
