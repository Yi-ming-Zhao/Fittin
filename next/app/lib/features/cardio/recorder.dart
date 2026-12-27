/// The recording that goes on, above every screen: leaving the screen does not stop it. It
/// listens to the positions, tells the core what happens and what the clocks say, and keeps
/// what the core answers. What a step, a pause or a lap is, the core decides.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../platform/phone.dart';
import 'cardio_api.dart';
import 'cardio_strings.dart';

/// How the search for a signal stands, before a start.
enum Signal { none, searching, ready }

class CardioRecorder extends ChangeNotifier with WidgetsBindingObserver {
  CardioRecorder._(this.app) {
    WidgetsBinding.instance.addObserver(this);
    app.onErased = release;
    _ticks.start();
  }

  static final _all = Expando<CardioRecorder>();

  /// The one recorder of an app.
  static CardioRecorder of(AppState app) => _all[app] ??= CardioRecorder._(app);

  final AppState app;

  /// Never runs back, whatever happens to the clock on the wall.
  final _ticks = Stopwatch();

  /// What is recorded now; null when nothing is.
  RecordingView? view;

  Signal signal = Signal.none;

  /// Why there are no positions: a [LocationProblem], or `weak`.
  String? problem;

  /// Metres the position may be off while a signal is looked for.
  double? accuracy;

  StreamSubscription<LocationFix>? _positions;
  Timer? _second;
  Timer? _patience;

  /// Requests are answered in order; an older answer never replaces a newer one.
  int _sent = 0, _shown = 0;

  static const _good = 50.0;

  bool get isRecording => view != null && view!.card.phase is! RecordingPhaseFinished;

  double get _now => DateTime.now().millisecondsSinceEpoch.toDouble();
  double get _tick => _ticks.elapsedMicroseconds / 1000;

  // ---- Before the start ----

  /// Looks for a signal. [ask]: the system may ask for permission now.
  Future<void> search({required bool ask}) async {
    if (isRecording || signal == Signal.searching) return;
    problem = null;
    signal = Signal.searching;
    notifyListeners();
    final location = app.phone.location;
    final wrong = await location.check(ask: ask);
    if (signal != Signal.searching) return;
    if (wrong != null) {
      return _noSignal(!ask && wrong == LocationProblem.denied ? null : wrong.name);
    }
    _patience = Timer(const Duration(seconds: 30), () {
      if (signal == Signal.searching) _noSignal('weak');
    });
    _positions = location.positions().listen((fix) {
      accuracy = fix.accuracy;
      if (fix.accuracy <= _good) {
        _patience?.cancel();
        signal = Signal.ready;
      }
      notifyListeners();
    }, onError: (Object _) => _noSignal(LocationProblem.off.name));
  }

  void _noSignal(String? why) {
    stopSearch();
    problem = why;
    notifyListeners();
  }

  void stopSearch() {
    _patience?.cancel();
    _patience = null;
    if (!isRecording) _listenNoMore();
    signal = Signal.none;
    accuracy = null;
  }

  void _listenNoMore() {
    _positions?.cancel().ignore();
    _positions = null;
  }

  // ---- Recording ----

  /// Begins. False when the core refused, as when another one is open.
  Future<bool> start(CardioActivityView activity, {required bool autoPause}) async {
    final id = 'cardio-record:${newId()}';
    final at = _now, tick = _tick;
    final started = await app.attempt(
      () => app.core.startRecording(
        id: id,
        activity: activity.id,
        at: at,
        ticks: tick,
        autoPause: autoPause && activity.gps,
      ),
    );
    if (started == null) return false;
    stopSearch();
    _listenNoMore();
    view = started;
    _go();
    notifyListeners();
    app.bodyChanged();
    return true;
  }

  /// Opens a recording that is not saved yet, as after the app was closed.
  Future<bool> open(String id) async {
    if (view?.card.id == id) return true;
    final found = await app.attempt(() => app.core.recording(id));
    if (found == null) return false;
    view = found;
    // A clock alone went on by itself. A route waits for the lifter to go on.
    if (found.card.phase is RecordingPhaseRecording) _go();
    notifyListeners();
    return true;
  }

  void _go() {
    _second ??= Timer.periodic(const Duration(seconds: 1), (_) => _send());
    if (view!.gps && _positions == null) {
      final w = CardioStrings(app.s);
      _positions = app.phone.location
          .positions(notice: (title: w.noticeTitle, text: w.noticeText(), channel: w.noticeChannel))
          .listen(_fix, onError: (Object _) => interrupt(), onDone: interrupt);
    }
  }

  void _halt() {
    _second?.cancel();
    _second = null;
    _listenNoMore();
  }

  void _fix(LocationFix fix) {
    // Some receivers send the last place they knew first.
    if ((_now - fix.at).abs() > 10000) return;
    _send([
      RecordingEventFix(
        lat: fix.lat,
        lon: fix.lon,
        at: fix.at,
        accuracy: fix.accuracy,
        altitude: fix.altitude,
      ),
    ]);
  }

  Future<RecordingView?> _send([List<RecordingEvent> events = const [], bool save = false]) async {
    final id = view?.card.id;
    if (id == null) return null;
    final number = ++_sent;
    final at = _now, tick = _tick;
    final laps = view!.laps.length;
    final answer = await app.attempt(
      () => app.core.record(id: id, at: at, ticks: tick, events: events, save: save),
    );
    if (answer == null || view?.card.id != id || number < _shown) return answer;
    _shown = number;
    view = answer;
    // A kilometre is felt in the pocket.
    if (answer.laps.length > laps && answer.laps.last.automatic) app.device.vibrate();
    notifyListeners();
    return answer;
  }

  Future<void> pause() async {
    // The route stops at once: a pause saves the battery too.
    _listenNoMore();
    await _send(const [RecordingEventPause()]);
  }

  Future<void> resume() async {
    if (view!.gps) {
      final wrong = await app.phone.location.check(ask: true);
      if (wrong != null) {
        problem = wrong.name;
        notifyListeners();
        return;
      }
    }
    problem = null;
    await _send(const [RecordingEventResume()]);
    if (isRecording) _go();
  }

  /// The positions stopped for good.
  Future<void> interrupt() async {
    if (!isRecording) return;
    _listenNoMore();
    await _send(const [RecordingEventInterrupt()]);
  }

  Future<void> lap() => _send(const [RecordingEventLap()]);

  Future<void> setAutoPause(bool on) => _send([RecordingEventAutoPause(on: on)]);

  Future<RecordingView?> finish() async {
    final done = await _send(const [RecordingEventFinish()]);
    if (done?.card.phase is RecordingPhaseFinished) _halt();
    return done;
  }

  /// Lets go of it: it was saved or thrown away.
  void release() {
    _halt();
    stopSearch();
    view = null;
    problem = null;
    notifyListeners();
    app.bodyChanged();
  }

  Future<bool> discard(String id) async {
    final gone = await app.attempt(() async {
      await app.core.discardRecording(id);
      return true;
    });
    if (gone == null) return false;
    if (view == null || view!.card.id == id) release();
    return true;
  }

  // ---- The app leaves the screen and comes back ----

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final gone = state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    if (gone && !isRecording) return stopSearch();
    if (!isRecording) return;
    if (state == AppLifecycleState.resumed) {
      _send();
    } else if (gone) {
      final blind = view!.gps && !app.phone.location.inBackground;
      if (blind && view!.card.phase is! RecordingPhasePaused) {
        interrupt();
      } else {
        _send(const [], true);
      }
    }
  }
}
