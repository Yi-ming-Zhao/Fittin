/// The sets a number of the review is made of, one card for each workout.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'progress_widgets.dart';
import 'review_strings.dart';

class ReviewSetsPage extends StatelessWidget {
  const ReviewSetsPage({super.key, required this.title, required this.eyebrow, required this.sets});

  final String title, eyebrow;

  /// The newest workout first, as the core sends them.
  final List<ReviewedSet> sets;

  @override
  Widget build(BuildContext context) {
    final r = ReviewStrings(context.s);
    final byWorkout = <String, List<ReviewedSet>>{};
    for (final set in sets) {
      byWorkout.putIfAbsent(set.set.workout, () => []).add(set);
    }
    return PageScaffold(
      key: const Key('review-sets'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: eyebrow, title: title, bottom: Space.x2),
        if (sets.isEmpty) EmptyState(icon: Icons.fitness_center_rounded, title: r.noSets, body: ''),
        for (final MapEntry(key: workout, value: sets) in byWorkout.entries) ...[
          SectionLabel(context.w.dayOf(sets.first.set.at), trailing: context.w.sets(sets.length)),
          RowsCard(
            inset: Space.x4,
            children: [
              for (final set in sets)
                ListRow(
                  key: Key('set-$workout-${set.set.set}'),
                  title: set.exercise.name,
                  sub: [
                    r.setNumber(set.number),
                    if (!set.rated) r.notRated else if (set.hard) r.hard,
                    ...r.observed(set.observed),
                    if (set.volume.value > 0) volumeText(set.volume),
                  ].join(' · '),
                  subLines: 2,
                  trailing: Text(
                    context.w.done(set.set.done, timed: set.timed),
                    style: context.type.numInline.copyWith(fontSize: 15),
                  ),
                  onTap: () => openWorkout(context, workout),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
