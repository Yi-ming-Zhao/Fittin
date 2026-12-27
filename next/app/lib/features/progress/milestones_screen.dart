/// Every milestone, the newest first, under its month: by lift, by kind and by time.
/// Opening the page marks them as seen; their dots stay until it is left.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'lift_screen.dart';
import 'progress_widgets.dart';
import 'reads.dart';

enum _Kind { all, estimated, lifted }

/// The times to look back, in days; null for all.
const _times = <int?>[null, 30, 90, 365];

class MilestonesScreen extends StatefulWidget {
  const MilestonesScreen({super.key});

  @override
  State<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends State<MilestonesScreen>
    with Reads<List<Milestone>, MilestonesScreen> {
  _Kind _kind = _Kind.all;
  String? _lift;
  int? _days;

  /// Those that were new when the page was opened.
  Set<String>? _new;

  @override
  Future<List<Milestone>> ask(Core core) async {
    final feed = await core.milestoneFeed();
    if (_new == null) {
      _new = {
        for (final one in feed)
          if (one.unread) _id(one),
      };
      if (_new!.isNotEmpty) await core.milestonesSeen();
    }
    return feed;
  }

  /// A set is named by its workout and its own id; one set can be two milestones.
  static String _id(Milestone one) => '${one.set.workout} ${one.set.set} ${one.kind.runtimeType}';

  bool _shows(Milestone one) {
    final estimated = one.kind is RecordKindEstimatedMax;
    return switch (_kind) {
          _Kind.all => true,
          _Kind.estimated => estimated,
          _Kind.lifted => !estimated,
        } &&
        (_lift == null || one.exercise.id == _lift) &&
        (_days == null || one.daysAgo <= _days!);
  }

  Future<void> _chooseTime() async {
    final w = context.w;
    final chosen = await showFittinSheet<(int?,)>(
      context,
      title: w.filterTime,
      builder: (sheet) => RowsCard(
        children: [
          for (final days in _times)
            ListRow(
              key: Key('time-$days'),
              title: days == null ? w.anyTime : w.lastDays(days),
              trailing: days == _days
                  ? Icon(Icons.check_rounded, size: 20, color: sheet.tokens.accent)
                  : null,
              onTap: () => Navigator.of(sheet).pop((days,)),
            ),
        ],
      ),
    );
    if (chosen != null && mounted) setState(() => _days = chosen.$1);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final all = answer;
    return PageScaffold(
      key: const Key('milestones-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: w.eyebrow, title: w.milestones, bottom: Space.x4),
        if (all == null)
          PageState(failed: failed, onRetry: read, skeleton: const [_Loading()])
        else if (all.isEmpty)
          EmptyState(
            icon: Icons.emoji_events_outlined,
            title: w.milestonesEmptyTitle,
            body: w.milestonesEmptyBody,
          )
        else
          ..._list(all),
      ],
    );
  }

  List<Widget> _list(List<Milestone> all) {
    final w = context.w;
    final t = context.tokens;
    final shown = [
      for (final one in all)
        if (_shows(one)) one,
    ];
    final lifts = <String, ExerciseName>{for (final one in all) one.exercise.id: one.exercise};
    final months = <((int, int), List<Milestone>)>[];
    for (final one in shown) {
      final day = at(one.set.at);
      final month = (day.year, day.month);
      if (months.lastOrNull?.$1 != month) months.add((month, []));
      months.last.$2.add(one);
    }
    return [
      FittinSegmented<_Kind>(
        value: _kind,
        options: [
          (_Kind.all, w.allTypes),
          (_Kind.estimated, w.typeEstimated),
          (_Kind.lifted, w.typeLifted),
        ],
        onChanged: (kind) => setState(() => _kind = kind),
      ),
      if (lifts.length > 1) ...[
        const SizedBox(height: Space.x2),
        Wrap(
          spacing: Space.x2,
          children: [
            FittinChip(
              key: const Key('any-lift'),
              label: w.anyLift,
              selected: _lift == null,
              onTap: () => setState(() => _lift = null),
            ),
            for (final lift in lifts.values)
              FittinChip(
                key: Key('of-${lift.id}'),
                label: w.shortName(lift),
                selected: _lift == lift.id,
                onTap: () => setState(() => _lift = lift.id),
              ),
          ],
        ),
      ],
      Row(
        children: [
          Expanded(
            child: Text(
              w.milestonesOf(shown.length),
              style: context.type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
            ),
          ),
          TextAction(
            key: const Key('choose-time'),
            icon: Icons.expand_more_rounded,
            label: _days == null ? w.anyTime : w.lastDays(_days!),
            onPressed: _chooseTime,
          ),
        ],
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: Space.x4),
          child: EmptyState(
            icon: Icons.emoji_events_outlined,
            title: w.milestonesEmptyTitle,
            body: w.milestonesEmptyBody,
            action: w.showAll,
            onAction: () => setState(() {
              _kind = _Kind.all;
              _lift = null;
              _days = null;
            }),
          ),
        ),
      for (final (i, (month, here)) in months.indexed) ...[
        SectionLabel(
          monthText(context.s, month.$1, month.$2),
          top: i == 0 ? Space.x1 : Space.section,
        ),
        RowsCard(
          inset: Space.x4 + DayBlock.widthOf(context) + Space.x3,
          children: [
            for (final one in here)
              MilestoneRow(
                key: Key('milestone-${_id(one)}'),
                milestone: one,
                unread: _new?.contains(_id(one)) ?? false,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => LiftScreen(exercise: one.exercise))),
              ),
          ],
        ),
      ],
      if (shown.isNotEmpty) HelpText(w.milestonesHelp),
    ];
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Skeleton(height: 40, radius: Radii.pill),
      SizedBox(height: Space.x6),
      Skeleton(width: 120, height: 11),
      SizedBox(height: Space.x4),
      Skeleton(height: 260, radius: Radii.card),
    ],
  );
}
