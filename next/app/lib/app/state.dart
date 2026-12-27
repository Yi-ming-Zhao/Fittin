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
  });

  final String workout;

  /// The set done last, and its exercise.
  final String entry;
  final String set;

  /// Milliseconds since 1970.
  final double since;

  /// Seconds it is meant to last; null when nothing is planned.
  final int? planned;

  /// When the planned rest is over.
  double? get end => planned == null ? null : since + planned! * 1000;

  /// Whole seconds from its start to [now].
  int secondsAt(double now) => math.max(0, (now - since) ~/ 1000);

  bool overAt(double now) => end != null && now >= end!;

  @override
  bool operator ==(Object other) =>
      other is RestTimer &&
      other.workout == workout &&
      other.set == set &&
      other.since == since &&
      other.planned == planned;

  @override
  int get hashCode => Object.hash(workout, set, since, planned);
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

  /// The rest that is counted now, on every screen.
  RestTimer? get rest {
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
  void showRest(String workout, RestView? view) {
    if (view != null) {
      _setRest(_timerOf(workout, view));
    } else if (_rest?.workout == workout) {
      _setRest(null);
    }
  }

  /// The rest starts again now, for a set that was logged late.
  void restartRest() {
    final rest = _rest;
    if (rest == null) return;
    final from = nowMs();
    device.prefs[_restFrom] = {'set': rest.set, 'from': from};
    device.savePrefs();
    _setRest(
      RestTimer(
        workout: rest.workout,
        entry: rest.entry,
        set: rest.set,
        since: from,
        planned: rest.planned,
      ),
    );
  }

  static const _restFrom = 'restFrom';

  RestTimer _timerOf(String workout, RestView view) {
    var since = view.since;
    // Started again by hand after this very set.
    if (device.prefs[_restFrom] case {'set': final set, 'from': final num from}
        when set == view.set && from > since) {
      since = from.toDouble();
    }
    return RestTimer(
      workout: workout,
      entry: view.entry,
      set: view.set,
      since: since,
      planned: view.planned,
    );
  }

  void _setRest(RestTimer? rest, {bool tell = true}) {
    if (rest == _rest) return;
    _rest = rest;
    _setAlarm();
    if (tell) notifyListeners();
  }

  void _setAlarm() {
    _restAlarm?.cancel();
    _restAlarm = null;
    final end = _rest?.end;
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
    for (final card in home.open) {
      final view = card.rest;
      if (view == null) continue;
      final timer = _timerOf(card.id, view);
      if (rest == null || timer.since > rest.since) rest = timer;
    }
    _setRest(rest, tell: false);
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
