/// Cardio on the Body tab: what is still open comes first, then one tap to start, the week,
/// and the last records.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/workout_row.dart';
import '../../widgets/cardio_rows.dart';
import 'activities_screen.dart';
import 'cardio_api.dart';
import 'cardio_record_screen.dart';
import 'cardio_records_screen.dart';
import 'cardio_strings.dart';
import 'import_screen.dart';
import 'record_screen.dart';
import 'recorder.dart';
import 'routes_screen.dart';

class CardioPage extends StatefulWidget {
  const CardioPage({super.key});

  @override
  State<CardioPage> createState() => _CardioPageState();
}

class _CardioPageState extends State<CardioPage> {
  CardioHub? _hub;
  bool _failed = false;
  int? _version;

  /// Also after an undo from a message, and when a recording was saved elsewhere.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.app.bodyVersion;
    if (version == _version) return;
    _version = version;
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final hub = await app.attempt(app.core.cardio, retry: again(_load));
    if (!mounted) return;
    setState(() {
      _hub = hub ?? _hub;
      _failed = hub == null;
    });
  }

  Future<void> _go(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _load();
  }

  Future<void> _continue(RecordingCard card) => _go(
    card.phase is RecordingPhaseFinished
        ? CardioRecordScreen.review(id: card.id)
        : RecordScreen.open(id: card.id),
  );

  /// One goes on at a time: its screen opens in place of a second one.
  Future<void> _start(CardioActivityView activity) async {
    final open = _hub!.open.where((card) => card.phase is! RecordingPhaseFinished).firstOrNull;
    if (open == null) return _go(RecordScreen(activity: activity));
    context.appRead.say(CardioStrings(context.appRead.s).finishFirst);
    await _continue(open);
  }

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final hub = _hub;
    if (hub == null) {
      return _failed
          ? OneColumn(
              child: FittinCard(
                child: ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load),
              ),
            )
          : const OneColumn(child: _HubSkeleton());
    }
    return TwoColumns(
      left: [
        for (final card in hub.open)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.cardGap),
            child: OpenRecordingCard(
              key: Key('open-${card.id}'),
              card: card,
              onTap: () => _continue(card),
            ),
          ),
        SectionLabel(
          w.start,
          top: Space.x2,
          link: w.allActivities,
          onLink: () => _go(ActivitiesScreen(onStart: _start)),
        ),
        _Tiles(activities: hub.quick, onStart: _start),
        if (hub.week.activities > 0) ...[
          SectionLabel(w.thisWeek),
          FittinCard(
            key: const Key('cardio-week'),
            child: CardioFacts(
              facts: [
                (w.activities, '${hub.week.activities}', null),
                (w.time, clock(hub.week.seconds.round()), null),
                if (hub.week.km != null) (w.distance, number1(hub.week.km!), 'km'),
              ],
            ),
          ),
        ],
      ],
      right: [
        SectionLabel(
          w.recent,
          top: TwoColumns.of(context) ? Space.x2 : Space.section,
          linkKey: const Key('records-all'),
          link: hub.records > hub.recent.length ? w.all : null,
          onLink: hub.records > hub.recent.length ? () => _go(const CardioRecordsScreen()) : null,
        ),
        if (hub.recent.isEmpty)
          FittinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.noneTitle, style: context.type.heading),
                const SizedBox(height: Space.x1),
                Text(w.noneBody, style: context.type.body.copyWith(color: context.tokens.fgMuted)),
              ],
            ),
          )
        else
          WorkoutGroup(
            children: [
              for (final card in hub.recent)
                CardioRow(
                  key: Key('cardio-${card.id}'),
                  card: card,
                  onTap: () => _go(CardioRecordScreen(id: card.id)),
                ),
            ],
          ),
        const SizedBox(height: Space.section),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('cardio-import'),
              icon: Icons.file_download_outlined,
              label: w.import,
              sub: w.importSub,
              onTap: () => _go(const ImportScreen()),
            ),
            SettingsRow(
              key: const Key('cardio-routes'),
              icon: Icons.route_outlined,
              label: w.routes,
              sub: w.routesSub,
              onTap: () => _go(const RoutesScreen()),
            ),
          ],
        ),
      ],
    );
  }
}

/// A record in a list of days.
class CardioRow extends StatelessWidget {
  const CardioRow({
    super.key,
    required this.card,
    this.withMonth = true,
    this.withIcon = false,
    this.onTap,
  });

  final CardioCard card;
  final bool withMonth;

  /// Its drawing in the colour of cardio before the name: in a list that has workouts too.
  final bool withIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DayRow(
    at: card.at,
    withMonth: withMonth,
    title: card.name,
    titleIcon: withIcon ? cardioIcon(card.icon) : null,
    value: card.km == null ? secondsText(card.seconds) : kmText(card.km!),
    lines: [
      if (card.km == null)
        CardioStrings(context.s).source(card.source)
      else
        secondsText(card.seconds),
    ],
    note: tempoText(card.tempo, pace: card.pace, speed: card.speed),
    onTap: onTap,
  );
}

/// An activity that goes on, or waits to be saved.
class OpenRecordingCard extends StatelessWidget {
  const OpenRecordingCard({super.key, required this.card, required this.onTap});

  final RecordingCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: CardioRecorder.of(context.app),
    builder: (context, _) {
      final live = CardioRecorder.of(context.appRead).view;
      final now = live?.card.id == card.id ? live!.card : card;
      final w = CardioStrings(context.s);
      final t = context.tokens;
      final type = context.type;
      final going = now.phase is RecordingPhaseRecording || now.phase is RecordingPhaseAutoPaused;
      final over = now.phase is RecordingPhaseFinished;
      final color = going
          ? t.success
          : over
          ? t.accent
          : t.warning;
      return FittinCard(
        highlight: true,
        glow: true,
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: Space.x2),
                      Flexible(
                        child: Text(
                          w.phase(now.phase),
                          style: type.label.copyWith(color: color),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.x2),
                  Text(now.name, style: type.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: Space.x1),
                  Text(
                    [secondsText(now.seconds), if (now.km != null) kmText(now.km!)].join(' · '),
                    style: type.numInline.copyWith(color: t.fgDim),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.x3),
            Icon(Icons.chevron_right_rounded, color: t.fgMuted),
          ],
        ),
      );
    },
  );
}

/// Four activities to start with one tap.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.activities, required this.onStart});

  final List<CardioActivityView> activities;
  final ValueChanged<CardioActivityView> onStart;

  @override
  Widget build(BuildContext context) {
    Widget row(List<CardioActivityView> pair) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, activity) in pair.indexed) ...[
            if (i > 0) const SizedBox(width: Space.cardGap),
            Expanded(
              child: _Tile(activity: activity, onTap: () => onStart(activity)),
            ),
          ],
        ],
      ),
    );
    return Column(
      children: [
        row(activities.take(2).toList()),
        const SizedBox(height: Space.cardGap),
        row(activities.skip(2).toList()),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.activity, required this.onTap});

  final CardioActivityView activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      key: Key('start-${activity.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(cardioIcon(activity.icon), size: 24, color: t.accent),
              const Spacer(),
              if (activity.gps) Icon(Icons.near_me_outlined, size: 16, color: t.fgMuted),
            ],
          ),
          const SizedBox(height: Space.x3),
          Text(
            activity.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: type.heading.copyWith(fontSize: 15, height: 20 / 15),
          ),
          Text(
            activity.lastAt == null ? w.never() : w.ago(activity.lastAt!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.label.copyWith(color: t.fgMuted),
          ),
        ],
      ),
    );
  }
}

class _HubSkeleton extends StatelessWidget {
  const _HubSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(height: Space.x10),
      Row(
        children: [
          Expanded(child: SkeletonCard(height: 116)),
          SizedBox(width: Space.cardGap),
          Expanded(child: SkeletonCard(height: 116)),
        ],
      ),
      SizedBox(height: Space.cardGap),
      Row(
        children: [
          Expanded(child: SkeletonCard(height: 116)),
          SizedBox(width: Space.cardGap),
          Expanded(child: SkeletonCard(height: 116)),
        ],
      ),
      SizedBox(height: Space.section),
      WorkoutGroup(children: [WorkoutRowSkeleton(), WorkoutRowSkeleton(), WorkoutRowSkeleton()]),
    ],
  );
}
