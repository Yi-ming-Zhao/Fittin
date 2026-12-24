/// The words about workouts that several features share, in English and Simplified Chinese.
library;

import '../app/strings.dart';

class WorkoutStrings {
  const WorkoutStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get freeTraining => _('Free training', '自由训练');

  /// The workouts the lifter discarded.
  String get putAway => _('Put away', '已放弃');
}
