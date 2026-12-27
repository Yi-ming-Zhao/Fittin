/// What the whole app shares: the core, the settings, the first screen's data, the rest
/// timer, and one place where failures are shown.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../bridge/core.dart';
import '../design/design.dart';
import '../platform/phone.dart';
import '../platform/platform.dart';
import 'account.dart';
import 'format.dart';
import 'look.dart';
import 'strings.dart';

enum Phase { starting, ready, unavailable }

/// The two pages of the Body tab.
enum BodyTabPage { body, cardio }

/// The rest since the set done last in an open workout, counted up until the next one is
/// done. The core says since when, so it is right after the app was away or closed.
@immutable
class RestTimer {
  const RestTimer({
    required this.workout,
    required this.entry,
    required this.set,
    required this.since,
    this.planned,
    this.pausedAt,
  });

  final String workout;

  /// The set done last, and its exercise.
  final String entry;
  final String set;

  /// Milliseconds since 1970.
  final double since;

  /// Seconds it is meant to last; null when nothing is planned.
  final int? planned;

  /// It stands still since then.
  final double? pausedAt;

  bool get paused => pausedAt != null;

  /// When the planned rest is over; nobody knows while it stands still.
  double? get end => planned == null || paused ? null : since + planned! * 1000;

  /// Whole seconds from its start to [now].
  int secondsAt(double now) => math.max(0, ((pausedAt ?? now) - since) ~/ 1000);

  bool overAt(double now) => planned != null && (pausedAt ?? now) >= since + planned! * 1000;

  RestTimer _with({required double since, double? pausedAt}) => RestTimer(
    workout: workout,
    entry: entry,
    set: set,
    since: since,
    planned: planned,
    pausedAt: pausedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is RestTimer &&
      other.workout == workout &&
      other.set == set &&
      other.since == since &&
      other.planned == planned &&
      other.pausedAt == pausedAt;

  @override
  int get hashCode => Object.hash(workout, set, since, planned, pausedAt);
}

class AppState extends ChangeNotifier implements LookStore {
  AppState({
    required this.core,
    required this.device,
    required this.deviceLanguage,
    this.forcedLanguage,
    this.prepare,
    String? forcedPalette,
    AccountLink? link,
    Phone? phone,
  }) : design = DesignController(device, forcedPalette: forcedPalette),
       phone = phone ?? openPhone() {
    design.store = this;
    account = AccountController(this, link: link);
    core.onAnswered = account.asked;
  }

  final Core core;
  final Device device;

  /// Photos, positions and files.
  final Phone phone;

  /// `en` or `zh`: what the device prefers, used until the lifter chooses.
  final String deviceLanguage;

  /// A preview build's `?lang=`: used instead of the lifter's choice, never saved.
  final String? forcedLanguage;

  /// Runs once before the first screen is read: a preview fills its core here.
  final Future<void> Function()? prepare;

  /// The palette and the glass.
  final DesignController design;

  /// Who is signed in, and how far this device and the account are the same.
  late final AccountController account;

  /// Short messages at the bottom of every screen.
  final toasts = ToastController();

  /// The shell's open tab, kept here so it survives the shell being built again (a language
  /// change); null until the lifter switches tabs.
  String? tab;
  final navigator = GlobalKey<NavigatorState>();

  Phase phase = Phase.starting;
  String? unavailableDetail;
  Settings? settings;
  Home? home;

  /// Grows each time Home is read again, so screens that show it reload what they made
  /// from it.
  int homeVersion = 0;

  /// Counts how often all data was replaced: another backup, or everything deleted.
  int dataVersion = 0;

  String get language => settings?.language ?? deviceLanguage;
  Strings get s => Strings(language);
  WeightUnit get unit => settings?.unit ?? const WeightUnitKg();

  /// The time, in milliseconds since 1970. A test has a clock of its own.
  double Function() nowMs = _now;
  static double _now() => DateTime.now().millisecondsSinceEpoch.toDouble();

  /// Nobody rests longer than this: the workout was left open. In seconds.
  static const _restForgotten = 3600;

  RestTimer? _rest;

  /// [_rest] is not counted: the lifter ended it, or rests start by hand.
  bool _restHeld = false;

  /// The rest that is counted now, on every screen.
  RestTimer? get rest => _restHeld ? null : _restNow;

  /// The rest that a tap would start, after the set done last.
  RestTimer? get heldRest => _restHeld ? _restNow : null;

  RestTimer? get _restNow {
    final rest = _rest;
    return rest == null || rest.secondsAt(nowMs()) > _restForgotten ? null : rest;
  }

  /// Sounds and vibrates when the planned rest is over, on whatever screen is open.
  Timer? _restAlarm;

  /// Stops what runs on its own, for a test that ends.
  void close() {
    _restAlarm?.cancel();
    _restAlarm = null;
    account.close();
  }

  /// The rest of [workout] as the core just told it; none when it has none.
  void showRest(String workout, RestView? view, {String? next}) {
    _restNext = next;
    if (view != null) {
      final (:rest, :held) = _kept(workout, view);
      _setRest(rest, held: held);
    } else if (_rest?.workout == workout) {
      _setRest(null);
    }
    _tellLockScreen();
  }

  /// The set that comes after the rest, as the lock screen says it.
  String? _restNext;

  /// The rest starts now: again, for a set that was logged late, or by hand.
  void restartRest() {
    if (_rest case final rest?) _keepRest(rest._with(since: nowMs()));
  }

  /// The rest stands still, or goes on from where it stood.
  void pauseRest(bool pause) {
    final rest = this.rest;
    if (rest == null || rest.paused == pause) return;
    final now = nowMs();
    _keepRest(
      pause
          ? rest._with(since: rest.since, pausedAt: now)
          : rest._with(since: rest.since + (now - rest.pausedAt!)),
    );
  }

  void endRest() {
    if (_rest case final rest?) _keepRest(rest, held: true);
  }

  /// What the lifter did to the rest after a set, on this device: the core only knows when
  /// the set was done.
  static const _restFrom = 'restFrom';

  void _keepRest(RestTimer rest, {bool held = false}) {
    device.prefs[_restFrom] = {
      'set': rest.set,
      'from': rest.since,
      if (rest.pausedAt != null) 'paused': rest.pausedAt,
      if (held) 'ended': true,
    };
    device.savePrefs();
    _setRest(rest, held: held);
  }

  /// The rest as the core tells it, with what the lifter did to it here. [held] when it is
  /// not counted.
  ({RestTimer rest, bool held}) _kept(String workout, RestView view) {
    final rest = RestTimer(
      workout: workout,
      entry: view.entry,
      set: view.set,
      since: view.since,
      planned: view.planned,
    );
    final Map<Object?, Object?> kept = switch (device.prefs[_restFrom]) {
      final Map<Object?, Object?> map when map['set'] == view.set => map,
      _ => const {},
    };
    if (kept['from'] case final num from when from >= view.since) {
      final paused = kept['paused'];
      return (
        rest: rest._with(
          since: from.toDouble(),
          pausedAt: paused is num ? paused.toDouble() : null,
        ),
        held: kept['ended'] == true,
      );
    }
    return (rest: rest, held: !autoRest);
  }

  // ---- How this phone behaves while training ----

  /// A rest starts by itself when a set is logged.
  bool get autoRest => device.prefs['autoRest'] != false;

  void setAutoRest(bool on) {
    // The rest that runs goes on; the change is about the next one.
    if (!on && rest != null) _keepRest(rest!);
    _setPref('autoRest', on);
  }

  bool get keepsAwake => device.prefs['keepAwake'] != false;

  void setKeepsAwake(bool on) {
    device.keepAwake(on);
    _setPref('keepAwake', on);
  }

  /// The rest stands on the lock screen. Off until the lifter wants it: only then the
  /// system asks whether it may.
  bool get restOnLockScreen => device.canShowRest && device.prefs['restOutside'] == true;

  Future<void> setRestOnLockScreen(bool on) async {
    if (on && !await device.allowRest()) {
      say(s.t('restOutsideNo'));
      return;
    }
    _setPref('restOutside', on);
    if (on) return _tellLockScreen();
    _notice = null;
    device.showRest(null);
  }

  RestNotice? _notice;

  void _tellLockScreen() {
    if (!restOnLockScreen) return;
    final rest = this.rest;
    final planned = rest?.planned;
    final notice = rest == null || rest.paused
        ? null
        : (
            title: s.t('restOutsideTitle'),
            overTitle: planned == null
                ? s.t('restOutsideTitle')
                : s.t('restOutsideOver', {'time': clock(planned)}),
            text: _restNext ?? '',
            channel: s.t('restOutsideChannel'),
            since: rest.since.round(),
            end: rest.end?.round(),
            color: design.theme.restWithin.toARGB32(),
            overColor: design.theme.restOver.toARGB32(),
          );
    if (notice == _notice) return;
    _notice = notice;
    device.showRest(notice);
  }

  /// The planned RPE stays hidden until the set is rated.
  bool get ratesFirst => device.prefs['rateFirst'] == true;

  void setRatesFirst(bool on) => _setPref('rateFirst', on);

  void _setPref(String key, Object value) {
    device.prefs[key] = value;
    device.savePrefs();
    notifyListeners();
  }

  void _setRest(RestTimer? rest, {bool held = false, bool tell = true}) {
    if (rest == _rest && held == _restHeld) return;
    _rest = rest;
    _restHeld = held;
    _setAlarm();
    _tellLockScreen();
    if (tell) notifyListeners();
  }

  void _setAlarm() {
    _restAlarm?.cancel();
    _restAlarm = null;
    final end = rest?.end;
    if (end == null) return;
    final left = end - nowMs();
    // A rest that was over while the app was closed says nothing now.
    if (left <= 0) return;
    _restAlarm = Timer(Duration(milliseconds: left.ceil()), () {
      _restAlarm = null;
      // Nor does one that was over while the phone slept.
      if (nowMs() - end > 5000) return;
      if (settings?.restSound ?? true) device.beep();
      if (settings?.restVibration ?? true) device.vibrate();
    });
  }

  /// Opens the core: the settings, the language, the first screen.
  Future<void> start() async {
    try {
      await prepare?.call();
      // What a closed app left there.
      if (restOnLockScreen) device.showRest(null);
      var settings = await core.settings();
      final chosen = forcedLanguage ?? device.prefs['language'];
      final wanted = chosen is String && (chosen == 'en' || chosen == 'zh')
          ? chosen
          : deviceLanguage;
      if (settings.language != wanted) settings = await core.setLanguage(wanted);
      this.settings = settings = await _bringOver(settings);
      design.adoptSettings(settings);
      _setHome(await core.home());
      phase = Phase.ready;
      unawaited(account.look());
    } on CoreUnavailable catch (error) {
      phase = Phase.unavailable;
      unavailableDetail = error.detail;
    } on CoreFailed catch (error) {
      phase = Phase.unavailable;
      unavailableDetail = '${error.failure}';
    }
    notifyListeners();
  }

  /// The alpha kept the look and the logging mode on the device only. They go to the core
  /// once, and are part of the backups from then on.
  Future<Settings> _bringOver(Settings settings) async {
    var now = settings;
    if (now.logging == null && device.prefs['logMode'] == 'classic') {
      now = await core.setLogging(const LoggingModeList());
    }
    if (now.palette != null || now.glass != null || !design.chosenHere) return now;
    for (final palette in design.customPalettes) {
      try {
        now = await core.savePalette(keptPalette(palette));
      } on PaletteRefused {
        // It could not be read well; the app has better ones.
      }
    }
    final chosen = design.chosenKey;
    if (FittinPaletteRegistry.tryDecode(chosen) != null ||
        now.palettes.any((own) => own.id == chosen)) {
      now = await core.setPalette(chosen);
    }
    return core.setGlass(design.glassOpacity);
  }

  void _setHome(Home home) {
    this.home = home;
    settings = home.settings;
    homeVersion++;
    // The open workout in which a set was done last.
    RestTimer? rest;
    var held = false;
    for (final card in home.open) {
      final view = card.rest;
      if (view == null) continue;
      final found = _kept(card.id, view);
      if (rest == null || found.rest.since > rest.since) (:rest, :held) = found;
    }
    _setRest(rest, held: held, tell: false);
  }

  /// Shows a new Home from an answer of the core.
  void showHome(Home home) {
    _setHome(home);
    notifyListeners();
  }

  /// The page of the Body tab that is open.
  BodyTabPage get bodyPage =>
      device.prefs['bodyPage'] == 'cardio' ? BodyTabPage.cardio : BodyTabPage.body;

  void openBodyPage(BodyTabPage page) {
    device.prefs['bodyPage'] = page.name;
    device.savePrefs();
    notifyListeners();
  }

  /// Grows when something about the body or cardio changed behind the screen that shows it:
  /// an undo from a message, an activity that was saved.
  int bodyVersion = 0;

  void bodyChanged() {
    bodyVersion++;
    notifyListeners();
  }

  /// Lets go of what the recorder holds.
  VoidCallback? onErased;

  /// The core has deleted everything: what is kept beside it goes too.
  Future<void> erased() async {
    onErased?.call();
    await phone.photos.deleteAll();
    await phone.clips.deleteAll();
    bodyChanged();
  }

  /// Switches the shell to a tab from anywhere ("Go to today's workout").
  void openTab(String id) {
    tab = id;
    notifyListeners();
  }

  /// Another device changed something, or the lifter chose what counts: what is on the
  /// screen is read again, where they are.
  Future<void> refreshAll() async {
    final home = await attempt(core.home, retry: refreshAll);
    if (home == null) return;
    design.adoptSettings(home.settings);
    showHome(home);
  }

  Future<void> refreshHome() async {
    final home = await attempt(core.home, retry: refreshHome);
    if (home != null) showHome(home);
  }

  /// After a backup was restored: every screen starts again from the first, the settings
  /// and names are read again in the app's language.
  Future<void> reloadAll(Home restored) async {
    navigator.currentState?.popUntil((route) => route.isFirst);
    tab = 'today';
    dataVersion++;
    showHome(restored);
    final settings = await attempt(core.settings, retry: () => reloadAll(restored));
    if (settings == null) return;
    this.settings = settings;
    design.adoptSettings(settings);
    final chosen = forcedLanguage ?? device.prefs['language'];
    final wanted = chosen == 'en' || chosen == 'zh' ? chosen as String : deviceLanguage;
    if (settings.language != wanted) {
      final changed = await attempt(() => core.setLanguage(wanted));
      if (changed != null) this.settings = changed;
    }
    await refreshHome();
    unawaited(account.replaced());
  }

  /// Runs [action] and returns its result, or null when it failed. A failure is shown
  /// once, here: as a message when the core refused, or as a screen over everything when
  /// the core cannot be reached. The message offers "Try again" when the caller says how:
  /// [retry] does the caller's whole step again (asking, and showing the answer), with the
  /// same ids, which the core does at most once.
  Future<T?> attempt<T>(Future<T> Function() action, {VoidCallback? retry}) async {
    try {
      return await action();
    } on CoreUnavailable catch (error) {
      phase = Phase.unavailable;
      unavailableDetail = error.detail;
      notifyListeners();
    } on CoreFailed catch (error) {
      debugPrint('core failed: ${error.failure}');
      final again = error.failure is FailureBadRequest ? null : retry;
      say(failureText(s, error.failure), action: s.t('retry'), onAction: again);
    }
    return null;
  }

  void say(String text, {String? action, VoidCallback? onAction, int seconds = 4}) {
    toasts.show(
      ToastMessage(
        text,
        action: onAction == null ? null : action,
        onAction: onAction,
        duration: Duration(seconds: seconds),
      ),
    );
  }

  Future<void> setLanguage(String language) async {
    final settings = await attempt(
      () => core.setLanguage(language),
      retry: () => setLanguage(language),
    );
    if (settings == null) return;
    device.prefs['language'] = language;
    device.savePrefs();
    this.settings = settings;
    notifyListeners();
    // Names come from the core in the language, so the first screen is read again.
    await refreshHome();
  }

  Future<void> setUnit(WeightUnit unit) async {
    final settings = await attempt(() => core.setUnit(unit), retry: () => setUnit(unit));
    if (settings == null) return;
    this.settings = settings;
    notifyListeners();
    await refreshHome();
  }

  /// Changes one setting and shows the answer. Returns whether it was done.
  Future<bool> change(Future<Settings> Function() ask) async {
    final settings = await attempt(ask, retry: () => change(ask));
    if (settings == null) return false;
    this.settings = settings;
    notifyListeners();
    return true;
  }

  /// The sets of a workout in a list, not one card at a time.
  bool get logsInList => settings?.logging is LoggingModeList;

  Future<void> setLogging(LoggingMode mode) async {
    // Shown at once: the session turns over under the thumb.
    settings = settings?.copyWith(logging: () => mode);
    notifyListeners();
    await change(() => core.setLogging(mode));
  }

  @override
  void palette(String key) => change(() => core.setPalette(key));

  @override
  void glass(double opacity) => change(() => core.setGlass(opacity));
}

extension Again on State {
  /// [step] for "Try again": done only while this screen is still shown.
  VoidCallback again(void Function() step) => () {
    if (mounted) step();
  };
}

/// Puts the [AppState] above every screen.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Without listening: for callbacks.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppOf on BuildContext {
  AppState get app => AppScope.of(this);
  AppState get appRead => AppScope.read(this);
  Strings get s => AppScope.of(this).s;
}
