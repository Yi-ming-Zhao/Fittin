/// A planned exercise in one line: "5 × 3+", "1 × 1 + 4 × 5", "5/3/1+", and the weight that
/// stands for it (the heaviest work set).
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import 'today_strings.dart';

class Prescription {
  const Prescription({required this.scheme, required this.set});

  final String scheme;

  /// The heaviest work set (the first when no weight is known), null without sets.
  final PlannedSet? set;

  factory Prescription.of(Strings s, PlannedSlot slot) {
    final work = slot.sets.where((set) => set.role is RoleWork).toList();
    final sets = work.isEmpty ? slot.sets : work;
    if (sets.isEmpty) return const Prescription(scheme: '', set: null);
    var top = sets.first;
    for (final set in sets) {
      if ((targetWeight(set.target)?.value ?? 0) > (targetWeight(top.target)?.value ?? 0)) {
        top = set;
      }
    }
    return Prescription(scheme: _scheme(s, sets, top), set: top);
  }

  static String _scheme(Strings s, List<PlannedSet> sets, PlannedSet top) {
    final t = TodayStrings(s);
    // "4 × max", but "5/3/1+": see [repsText].
    final afterFixed = sets.first.reps is! RepsAmrap;
    final rpe = top.rpe == null ? '' : ' @${number(top.rpe!)}';
    final n = sets.length;
    final last = sets.last.reps;
    final runs = <(int, String)>[];
    for (final set in sets) {
      final reps = repsText(s, set.reps, afterFixed: afterFixed);
      if (runs.isNotEmpty && runs.last.$2 == reps) {
        runs.last = (runs.last.$1 + 1, reps);
      } else {
        runs.add((1, reps));
      }
    }
    String text;
    if (runs.length == 1) {
      text = '$n × ${runs.single.$2}';
    } else if (last is RepsAmrap &&
        runs.length == 2 &&
        runs.last.$1 == 1 &&
        _least(sets.first) == last.min) {
      // Only the last set is open: lifters write "5 × 3+".
      text = '$n × ${runs.last.$2}';
    } else if (runs.length == n && n <= 5) {
      text = runs.map((run) => run.$2).join('/');
    } else if (runs.length == 2) {
      text = runs.map((run) => '${run.$1} × ${run.$2}').join(' + ');
    } else {
      text = t.sets(n);
    }
    if (sets.any((set) => set.optional)) text = t.upTo(text);
    return '$text$rpe';
  }

  static int? _least(PlannedSet set) => set.reps is RepsFixed ? minReps(set.reps) : null;
}
