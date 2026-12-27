/// What is new since the lifter last looked, opened from the trophy on Today.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'lift_screen.dart';
import 'progress_strings.dart';
import 'progress_widgets.dart';

/// So many stand here; the PR tab has them all.
const _shown = 5;

/// Shows the new ones of [milestones] and marks them as seen.
Future<void> showNewMilestones(BuildContext context, List<Milestone> milestones) async {
  final app = context.appRead;
  final w = ProgressStrings(app.s);
  final fresh = [
    for (final one in milestones)
      if (one.unread) one,
  ];
  unawaited(app.attempt(() => app.core.milestonesSeen()));
  final go = await showFittinSheet<void Function()>(
    context,
    eyebrow: w.unread(fresh.length),
    title: w.milestones,
    builder: (sheet) => SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowsCard(
            inset: Space.x4 + DayBlock.widthOf(sheet) + Space.x3,
            children: [
              for (final (at, one) in fresh.take(_shown).indexed)
                MilestoneRow(
                  key: Key('new-$at'),
                  milestone: one,
                  unread: false,
                  onTap: () => Navigator.of(sheet).pop(
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => LiftScreen(exercise: one.exercise)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.x4),
          SecondaryButton(
            key: const Key('to-records'),
            label: w.toRecords,
            onPressed: () => Navigator.of(sheet).pop(() => app.openTab('pr')),
          ),
        ],
      ),
    ),
  );
  if (context.mounted) go?.call();
}
