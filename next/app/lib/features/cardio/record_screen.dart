/// Recording an activity: getting ready, the numbers while it goes on, and a lock against
/// touches in the pocket. When it is over the look at it opens (CardioRecordScreen.review).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/phone.dart';
import '../../widgets/set_sheets.dart';
import '../../widgets/cardio_rows.dart';
import 'cardio_api.dart';
import 'cardio_editor_screen.dart';
import 'cardio_record_screen.dart';
import 'cardio_strings.dart';
import 'laps_list.dart';
import 'recorder.dart';
import 'route_drawing.dart';

class RecordScreen extends StatefulWidget {
  /// Before a start.
  const RecordScreen({super.key, required CardioActivityView this.activity}) : id = null;

  /// Back to one that is open.
  const RecordScreen.open({super.key, required String this.id}) : activity = null;

  final CardioActivityView? activity;
  final String? id;

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  late final _recorder = CardioRecorder.of(context.appRead);
  bool _locked = false;
  bool _starting = false;
  BackgroundStatus? _background;

  bool get _autoPause => context.appRead.device.prefs['autoPause'] == true;

  @override
  void initState() {
    super.initState();
    if (widget.id case final id?) {
      _recorder.open(id);
    } else if (widget.activity!.gps) {
      _recorder.search(ask: false);
      _lookAtBackground();
    }
  }

  @override
  void dispose() {
    if (!_recorder.isRecording) _recorder.stopSearch();
    super.dispose();
  }

  Future<void> _lookAtBackground({bool ask = false}) async {
    final status = await context.appRead.phone.background.status(askNotifications: ask);
    if (mounted) setState(() => _background = status);
  }

  Future<void> _start() async {
    if (_starting) return;
    setState(() => _starting = true);
    HapticFeedback.mediumImpact();
    if (widget.activity!.gps) await _lookAtBackground(ask: true);
    await _recorder.start(widget.activity!, autoPause: _autoPause);
    if (mounted) setState(() => _starting = false);
  }

  Future<void> _byHand() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CardioEditorScreen.fresh(activity: widget.activity!)),
    );
    if (saved == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    final done = await _recorder.finish();
    if (done == null || !mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => CardioRecordScreen.review(id: done.card.id)),
    );
  }

  Future<void> _more() async {
    final w = CardioStrings(context.appRead.s);
    final view = _recorder.view!;
    await showMenuSheet(
      context,
      eyebrow: w.phase(view.card.phase),
      title: view.card.name,
      lines: [
        if (view.gps)
          menuLine(
            view.autoPause ? Icons.toggle_on_rounded : Icons.toggle_off_outlined,
            w.autoPause,
            () {
              _keepAutoPause(!view.autoPause);
              _recorder.setAutoPause(!view.autoPause);
            },
            sub: w.autoPauseSub,
          ),
        menuLine(Icons.delete_outline_rounded, w.discard, _discard, danger: true),
      ],
    );
  }

  void _keepAutoPause(bool on) {
    final device = context.appRead.device;
    device.prefs['autoPause'] = on;
    device.savePrefs();
  }

  Future<void> _discard() async {
    if (await confirmDiscard(context) && mounted) {
      if (await _recorder.discard(_recorder.view!.card.id) && mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _recorder,
    builder: (context, _) {
      final view = _recorder.view;
      // A view of another one, or of one that is over, belongs to another screen.
      if (view != null && view.card.phase is! RecordingPhaseFinished) return _going(view);
      if (widget.activity case final activity?) return _ready(activity);
      return const PageScaffold(layout: PageLayout.detail, children: [SkeletonCard(height: 360)]);
    },
  );

  // ---- Getting ready ----

  Widget _ready(CardioActivityView activity) {
    final s = context.s;
    final w = CardioStrings(s);
    final gps = activity.gps;
    final location = context.app.phone.location;
    final signal = _recorder.signal;
    final problem = _recorder.problem;
    final ready = !gps || signal == Signal.ready;
    final settings = problem == LocationProblem.deniedForever.name;
    final asks = gps && signal == Signal.none;
    final background = _background;
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: PageBottom(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (asks)
              PrimaryButton(
                key: const Key('use-location'),
                label: settings
                    ? w.openSettings
                    : problem == null
                    ? w.allow
                    : w.tryAgain,
                icon: Icons.near_me_rounded,
                onPressed: () => settings ? location.openSettings() : _recorder.search(ask: true),
              )
            else
              PrimaryButton(
                key: const Key('record-start'),
                label: w.startButton,
                icon: Icons.play_arrow_rounded,
                loading: _starting,
                onPressed: ready && !_starting ? _start : null,
              ),
            TextAction(key: const Key('by-hand'), label: w.byHand, onPressed: _byHand),
          ],
        ),
      ),
      children: [
        ScreenHeader(eyebrow: w.cardio, title: activity.name, back: true),
        FittinCard(
          highlight: true,
          glow: true,
          padding: const EdgeInsets.fromLTRB(Space.card, Space.x8, Space.card, Space.x8),
          child: gps
              ? _SignalView(recorder: _recorder)
              : _Situation(icon: Icons.timer_outlined, title: w.clockTitle, body: w.clockBody),
        ),
        if (gps) ...[
          const SizedBox(height: Space.cardGap),
          RowGroup(
            children: [
              SettingsRow(
                key: const Key('auto-pause'),
                icon: Icons.pause_circle_outline_rounded,
                label: w.autoPause,
                sub: w.autoPauseSub,
                trailing: Switch(
                  value: _autoPause,
                  onChanged: (on) => setState(() => _keepAutoPause(on)),
                ),
                onTap: () => setState(() => _keepAutoPause(!_autoPause)),
              ),
              if (background != null)
                SettingsRow(
                  key: const Key('background'),
                  icon: background.allGood
                      ? Icons.screen_lock_portrait_outlined
                      : Icons.battery_alert_rounded,
                  label: w.background,
                  sub: background.powerSaver
                      ? w.backgroundSaver
                      : !background.batteryUnrestricted
                      ? w.backgroundBattery
                      : !background.notifications
                      ? w.backgroundNotice
                      : w.backgroundGood,
                  chevron: !background.allGood,
                  onTap: background.allGood
                      ? null
                      : () async {
                          await context.appRead.phone.background.openSettings();
                          await _lookAtBackground();
                        },
                ),
            ],
          ),
          if (!location.inBackground) ...[
            const SizedBox(height: Space.x4),
            _Hint(icon: Icons.info_outline_rounded, text: w.webNote),
          ],
        ],
      ],
    );
  }

  // ---- While it goes on ----

  Widget _going(RecordingView view) {
    final w = CardioStrings(context.s);
    final paused =
        view.card.phase is RecordingPhasePaused || view.card.phase is RecordingPhaseInterrupted;
    final problem = _recorder.problem;
    return PopScope(
      canPop: !_locked,
      child: PageScaffold(
        layout: PageLayout.detail,
        bottomBar: PageBottom(
          child: _locked
              ? _Unlock(label: w.unlock, onUnlocked: () => setState(() => _locked = false))
              : _Dock(
                  paused: paused,
                  w: w,
                  onLap: _recorder.lap,
                  onPause: _recorder.pause,
                  onResume: _recorder.resume,
                  onFinish: _finish,
                  onLock: () => setState(() => _locked = true),
                ),
        ),
        children: [
          AbsorbPointer(
            absorbing: _locked,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  eyebrow: w.cardio,
                  title: view.card.name,
                  back: true,
                  bottom: Space.x2,
                  trailing: [
                    GlassIconButton(
                      key: const Key('record-more'),
                      icon: Icons.more_horiz_rounded,
                      tooltip: w.options,
                      onPressed: _more,
                    ),
                  ],
                ),
                _Status(view: view),
                const SizedBox(height: Space.x5),
                _Clock(view: view),
                if (view.gps) ...[const SizedBox(height: Space.x6), _Numbers(view: view)],
                if (view.card.phase is RecordingPhaseInterrupted) ...[
                  const SizedBox(height: Space.x5),
                  _Hint(
                    icon: Icons.info_outline_rounded,
                    text: problem == null ? w.interruptedBody : w.locationProblem(problem),
                  ),
                ],
                if (view.gps && view.card.km != null) ...[
                  const SizedBox(height: Space.x6),
                  _LiveRoute(id: view.card.id, seconds: view.elapsed),
                ],
                if (view.laps.isNotEmpty) ...[
                  SectionLabel(w.laps, top: Space.x6),
                  LapsList(laps: view.laps, tempo: view.tempo, running: view.lap),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks before a recording is thrown away. True: yes.
Future<bool> confirmDiscard(BuildContext context) async {
  final s = context.appRead.s;
  final w = CardioStrings(s);
  final sure = await showFittinDialog<bool>(
    context,
    title: w.discardTitle,
    body: w.discardBody,
    actions: [DialogAction(s.t('cancel'), false), DialogAction(w.discard, true, destructive: true)],
  );
  return sure ?? false;
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: t.warning),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Text(text, style: context.type.label.copyWith(color: t.fgDim)),
        ),
      ],
    );
  }
}

/// A drawn state in the middle of the card: a line icon in a circle, a title and a line.
class _Situation extends StatelessWidget {
  const _Situation({required this.icon, required this.title, required this.body, this.color});

  final IconData icon;
  final String title;
  final String body;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final color = this.color ?? t.accent;
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.08),
            border: Border.all(color: color.withValues(alpha: 0.5), width: hairline(context)),
          ),
          child: Icon(icon, size: 36, color: color),
        ),
        const SizedBox(height: Space.x5),
        Text(title, textAlign: TextAlign.center, style: type.heading),
        const SizedBox(height: Space.x2),
        Text(
          body,
          textAlign: TextAlign.center,
          style: type.body.copyWith(color: t.fgMuted),
        ),
      ],
    );
  }
}

/// Whether there is a signal, before a start.
class _SignalView extends StatelessWidget {
  const _SignalView({required this.recorder});

  final CardioRecorder recorder;

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final problem = recorder.problem;
    return Semantics(
      liveRegion: true,
      child: switch (recorder.signal) {
        Signal.ready => _Situation(
          icon: Icons.near_me_rounded,
          color: t.success,
          title: w.ready(recorder.accuracy!.ceil()),
          body: w.allowBody,
        ),
        Signal.searching => _Situation(
          icon: Icons.satellite_alt_rounded,
          title: w.searching,
          body: w.searchingBody,
        ),
        Signal.none => _Situation(
          icon: problem == null ? Icons.near_me_outlined : Icons.location_off_outlined,
          color: problem == null ? null : t.warning,
          title: problem == null ? w.allowTitle : w.noSignal,
          body: problem == null ? w.allowBody : w.locationProblem(problem),
        ),
      },
    );
  }
}

/// What it is doing, with a dot, and how good the position is.
class _Status extends StatelessWidget {
  const _Status({required this.view});

  final RecordingView view;

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final phase = view.card.phase;
    final going = phase is RecordingPhaseRecording;
    final color = going ? t.success : t.warning;
    final accuracy = view.accuracy;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(w.phase(phase), style: type.label.copyWith(color: color)),
          ),
          if (view.gps && going) ...[
            Icon(
              accuracy == null ? Icons.location_off_outlined : Icons.near_me_outlined,
              size: 15,
              color: accuracy == null ? t.warning : t.fgMuted,
            ),
            const SizedBox(width: Space.x1),
            Text(
              accuracy == null ? w.noSignal : w.accuracy(accuracy.ceil()),
              style: type.label.copyWith(
                color: accuracy == null ? t.warning : t.fgMuted,
                fontFeatures: tabular,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The time spent moving, as large as it gets.
class _Clock extends StatelessWidget {
  const _Clock({required this.view});

  final RecordingView view;

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final quiet = view.card.phase is! RecordingPhaseRecording;
    final pauses = view.elapsed - view.card.seconds >= 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(w.movingTime),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            secondsText(view.card.seconds.floorToDouble()),
            key: const Key('moving-time'),
            style: type
                .numberAt(88, color: quiet ? t.fgMuted : t.fg)
                .copyWith(height: 1.1, fontFeatures: tabular),
          ),
        ),
        if (pauses)
          Text(
            '${w.withPauses} ${secondsText(view.elapsed.floorToDouble())}',
            style: type.label.copyWith(color: t.fgMuted, fontFeatures: tabular),
          ),
      ],
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.view});

  final RecordingView view;

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final km = view.card.km;
    final now = tempoValue(view.tempo, pace: view.paceNow, speed: view.speedNow);
    return FittinCard(
      child: CardioFacts(
        facts: [
          (w.distance, km == null ? '—' : kmNumber(km), km == null ? null : 'km'),
          tempoFact(
            context,
            w.avgPace,
            w.avgSpeed,
            view.tempo,
            paceValue: view.pace,
            speedValue: view.speed,
          ),
          (w.now, now?.$1 ?? '—', now?.$2),
        ],
      ),
    );
  }
}

/// The route so far. It is read again every ten seconds: the drawing is for a glance.
class _LiveRoute extends StatefulWidget {
  const _LiveRoute({required this.id, required this.seconds});

  final String id;
  final double seconds;

  @override
  State<_LiveRoute> createState() => _LiveRouteState();
}

class _LiveRouteState extends State<_LiveRoute> {
  RouteView? _route;
  double _read = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_LiveRoute old) {
    super.didUpdateWidget(old);
    if (widget.seconds - _read >= 10) _load();
  }

  Future<void> _load() async {
    _read = widget.seconds;
    final app = context.appRead;
    try {
      final route = await app.core.route(widget.id);
      if (mounted) setState(() => _route = route);
    } on CoreFailed {
      // Saved or thrown away meanwhile.
    }
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    return FittinCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: SizedBox(
          height: 200,
          child: route == null ? null : RouteDrawing(route: route, live: true),
        ),
      ),
    );
  }
}

/// Three things under the thumb: while it goes on Lap, Pause and the lock; while it is paused
/// Finish and Continue.
class _Dock extends StatelessWidget {
  const _Dock({
    required this.paused,
    required this.w,
    required this.onLap,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
    required this.onLock,
  });

  final bool paused;
  final CardioStrings w;
  final VoidCallback onLap, onPause, onResume, onFinish, onLock;

  static const _height = 64.0;

  @override
  Widget build(BuildContext context) => paused
      ? Row(
          children: [
            Expanded(
              flex: 2,
              child: SecondaryButton(
                key: const Key('record-finish'),
                label: w.finish,
                icon: Icons.stop_rounded,
                height: _height,
                onPressed: onFinish,
              ),
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              flex: 3,
              child: PrimaryButton(
                key: const Key('record-resume'),
                label: w.resume,
                icon: Icons.play_arrow_rounded,
                height: _height,
                onPressed: onResume,
              ),
            ),
          ],
        )
      : Row(
          children: [
            _Round(
              key: const Key('record-lap'),
              icon: Icons.flag_outlined,
              label: w.lap,
              onTap: onLap,
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              child: PrimaryButton(
                key: const Key('record-pause'),
                label: w.pause,
                icon: Icons.pause_rounded,
                height: _height,
                haptic: Haptic.medium,
                onPressed: onPause,
              ),
            ),
            const SizedBox(width: Space.x3),
            _Round(
              key: const Key('record-lock'),
              icon: Icons.lock_outline_rounded,
              label: w.lock,
              onTap: onLock,
            ),
          ],
        );
}

class _Round extends StatelessWidget {
  const _Round({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.light,
      borderRadius: BorderRadius.circular(Radii.pill),
      semanticLabel: label,
      excludeChildSemantics: true,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: t.surface,
          border: Border.all(color: t.border),
        ),
        child: Icon(icon, size: 26, color: t.fg),
      ),
    );
  }
}

/// The only thing that can be touched while the screen is locked. It has to be held, and
/// fills up meanwhile.
class _Unlock extends StatefulWidget {
  const _Unlock({required this.label, required this.onUnlocked});

  final String label;
  final VoidCallback onUnlocked;

  @override
  State<_Unlock> createState() => _UnlockState();
}

class _UnlockState extends State<_Unlock> with SingleTickerProviderStateMixin {
  late final _held = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      HapticFeedback.mediumImpact();
      widget.onUnlocked();
    });

  @override
  void dispose() {
    _held.dispose();
    super.dispose();
  }

  /// The finger leaves; after unlocking the button may be gone before that.
  void _let(PointerEvent _) {
    if (mounted) _held.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: widget.label,
      onLongPress: widget.onUnlocked,
      excludeSemantics: true,
      child: Listener(
        key: const Key('record-unlock'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _held.forward(from: 0),
        onPointerUp: _let,
        onPointerCancel: _let,
        child: AnimatedBuilder(
          animation: _held,
          builder: (context, child) => Container(
            height: 64,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.pill),
              color: t.surface,
              border: Border.all(color: t.accent),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _held.value,
                  child: ColoredBox(color: t.accentDim),
                ),
                child!,
              ],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_rounded, size: 22, color: t.accent),
              const SizedBox(width: Space.x2),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.body.copyWith(color: t.fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
