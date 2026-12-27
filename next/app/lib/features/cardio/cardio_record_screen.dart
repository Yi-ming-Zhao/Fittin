/// One activity: its route, its numbers, its laps. The same look before it is saved, with
/// the button that saves it.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_sheets.dart';
import '../../widgets/cardio_rows.dart';
import 'cardio_api.dart';
import 'cardio_editor_screen.dart';
import 'cardio_strings.dart';
import 'laps_list.dart';
import 'record_screen.dart' show confirmDiscard;
import 'recorder.dart';
import 'route_in_account.dart';
import 'route_map.dart';

class CardioRecordScreen extends StatefulWidget {
  const CardioRecordScreen({super.key, required this.id}) : review = false;

  /// A recording that is over and not saved yet.
  const CardioRecordScreen.review({super.key, required this.id}) : review = true;

  final String id;
  final bool review;

  @override
  State<CardioRecordScreen> createState() => _CardioRecordScreenState();
}

class _CardioRecordScreenState extends State<CardioRecordScreen> {
  CardioRecordView? _record;
  RouteView? _route;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await app.attempt(() async {
      final record = widget.review
          ? (await app.core.recording(widget.id)).record!
          : await app.core.cardioRecord(widget.id);
      return (record, record.route ? await app.core.route(widget.id) : null);
    }, retry: again(_load));
    if (!mounted) return;
    setState(() {
      _failed = read == null;
      if (read == null) return;
      _record = read.$1;
      _route = read.$2;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = context.appRead;
    final saved = await app.attempt(() => app.core.saveRecording(widget.id), retry: again(_save));
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved == null) return;
    // Something the activity needs was not measured: the form asks for it.
    if (saved.problems.isNotEmpty) return _edit(saved.problems);
    _done();
  }

  void _done() {
    final app = context.appRead;
    CardioRecorder.of(app).release();
    Navigator.of(context).pop();
    app.say(CardioStrings(app.s).saved);
  }

  Future<void> _edit([List<CardioProblem> problems = const []]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            CardioEditorScreen(record: _record!, review: widget.review, problems: problems),
      ),
    );
    if (saved != true || !mounted) return;
    widget.review ? _done() : await _load();
  }

  Future<void> _discard() async {
    if (!await confirmDiscard(context) || !mounted) return;
    if (await CardioRecorder.of(context.appRead).discard(widget.id) && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final gone = await app.attempt(() => app.core.deleteCardioRecord(widget.id));
    if (gone == null || !mounted) return;
    Navigator.of(context).pop();
    app.say(
      CardioStrings(app.s).deleted,
      action: app.s.t('undo'),
      onAction: () async {
        await app.attempt(() => app.core.deleteCardioRecord(widget.id, deleted: false));
        app.bodyChanged();
      },
    );
  }

  Future<void> _export() async {
    final app = context.appRead;
    final w = CardioStrings(app.s);
    final sure = await showFittinDialog<bool>(
      context,
      title: w.exportTitle,
      body: w.exportBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(w.export, true, primary: true),
      ],
    );
    if (sure != true || !mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    final file = await app.attempt(() => app.core.exportRoute(widget.id));
    if (file == null) return;
    await app.phone.files.give(
      name: file.name,
      mime: 'application/gpx+xml',
      bytes: utf8.encode(file.text),
      origin: box.localToGlobal(Offset.zero) & const Size(1, 1),
    );
  }

  Future<void> _deleteRoute() async {
    final app = context.appRead;
    final w = CardioStrings(app.s);
    final sure = await showFittinDialog<bool>(
      context,
      title: w.deleteRouteTitle,
      body: w.deleteRouteBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(w.delete, true, destructive: true),
      ],
    );
    if (sure != true || !mounted) return;
    final left = await app.attempt(() => app.core.deleteRoute(widget.id));
    if (left != null && mounted) {
      setState(() {
        _record = left;
        _route = null;
      });
    }
  }

  Future<void> _menu() async {
    final w = CardioStrings(context.appRead.s);
    final record = _record!;
    await showMenuSheet(
      context,
      title: record.card.name,
      lines: [
        menuLine(Icons.edit_outlined, w.edit, _edit),
        if (!widget.review && record.route) ...[
          menuLine(Icons.ios_share_rounded, w.exportGpx, _export),
          menuLine(Icons.wrong_location_outlined, w.deleteRoute, _deleteRoute),
        ],
        widget.review
            ? menuLine(Icons.delete_outline_rounded, w.discard, _discard, danger: true)
            : menuLine(Icons.delete_outline_rounded, w.deleteRecord, _delete, danger: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = CardioStrings(s);
    final record = _record;
    if (record == null) {
      return PageScaffold(
        layout: PageLayout.detail,
        children: [
          ScreenHeader(eyebrow: w.cardio, title: w.cardio, back: true),
          _failed
              ? FittinCard(
                  child: ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load),
                )
              : const SkeletonCard(height: 420),
        ],
      );
    }
    final card = record.card;
    final route = _route;
    // What stands in the large row is not said again below it.
    final large = {
      CardioMetricDuration,
      CardioMetricDistance,
      if (tempoValue(card.tempo, pace: card.pace, speed: card.speed) != null)
        card.tempo is TempoKmPerHour ? CardioMetricSpeed : CardioMetricPace,
    };
    final more = [
      for (final value in record.metrics)
        if (!large.contains(value.metric.runtimeType)) value,
    ];
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: widget.review
          ? PageBottom(
              child: PrimaryButton(
                key: const Key('cardio-save'),
                label: w.saveActivity,
                icon: Icons.check_rounded,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            )
          : null,
      children: [
        ScreenHeader(
          eyebrow: widget.review ? w.phase(const RecordingPhaseFinished()) : w.source(card.source),
          title: card.name,
          subtitle: '${dateText(s, card.at)} · ${timeText(card.at)}',
          back: true,
          trailing: [
            GlassIconButton(
              key: const Key('cardio-menu'),
              icon: Icons.more_horiz_rounded,
              tooltip: w.options,
              onPressed: _menu,
            ),
          ],
        ),
        if (route != null) ...[
          RoutePanel(
            id: widget.id,
            route: route,
            title: card.name,
            // The picture of a map is only for what is kept.
            withMap: !widget.review,
          ),
          const SizedBox(height: Space.cardGap),
        ],
        FittinCard(
          highlight: true,
          child: CardioFacts(
            facts: [
              (w.time, secondsText(card.seconds), null),
              if (card.km != null) (w.distance, kmNumber(card.km!), 'km'),
              if (card.pace != null || card.speed != null)
                tempoFact(
                  context,
                  w.avgPace,
                  w.avgSpeed,
                  card.tempo,
                  paceValue: card.pace,
                  speedValue: card.speed,
                ),
            ],
          ),
        ),
        if (more.isNotEmpty || record.elapsed != null) ...[
          const SizedBox(height: Space.cardGap),
          FittinCard(
            padding: const EdgeInsets.symmetric(horizontal: Space.card, vertical: Space.x2),
            child: Column(
              children: [
                for (final (i, (label, value, unit)) in [
                  if (record.elapsed != null) (w.withPauses, secondsText(record.elapsed!), ''),
                  for (final value in more)
                    (
                      w.metric(value.metric),
                      metricValue(value, card.tempo).$1,
                      metricValue(value, card.tempo).$2,
                    ),
                ].indexed) ...[
                  if (i > 0)
                    Container(height: hairline(context), color: context.tokens.borderSubtle),
                  _Fact(label: label, value: value, unit: unit),
                ],
              ],
            ),
          ),
        ],
        if (record.note.isNotEmpty) ...[
          const SizedBox(height: Space.cardGap),
          FittinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(w.note),
                const SizedBox(height: Space.x2),
                Text(record.note, style: context.type.body),
              ],
            ),
          ),
        ],
        if (route != null && !widget.review) RouteInAccount(record: widget.id),
        if (record.laps.isNotEmpty) ...[
          SectionLabel(w.laps),
          LapsList(laps: record.laps, tempo: card.tempo),
        ],
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.unit});

  final String label, value, unit;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 46),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: context.type.body.copyWith(color: context.tokens.fgDim)),
          ),
          const SizedBox(width: Space.x3),
          BigNum(value, unit: unit.isEmpty ? null : unit, size: NumSize.inline, fit: false),
        ],
      ),
    ),
  );
}
