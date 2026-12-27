/// What differs between a browser and a phone, behind one door: where the app's own small
/// settings live (theme, the chosen language, the rest timer), sound, vibration and
/// keeping the screen on.
library;

import 'dart:typed_data';

import 'platform_native.dart' if (dart.library.js_interop) 'platform_web.dart' as impl;

/// A rest on the lock screen. The system counts it up from [since] by itself, and changes
/// to the other title and colour at [end], also when the app sleeps.
typedef RestNotice = ({
  String title,
  String overTitle,
  String text,

  /// What the notification settings of the phone call it.
  String channel,

  /// Milliseconds since 1970; without [end] nothing is planned.
  int since,
  int? end,

  /// ARGB.
  int color,
  int overColor,
});

abstract interface class Device {
  /// Settings of the app itself, not of the training: they are not in the core.
  Map<String, Object?> get prefs;
  void savePrefs();

  /// Called on a tap, so a browser lets the page make sound later.
  void unlockSound();
  void beep();
  void vibrate();

  /// Keeps the screen on while a workout is open, where the platform allows it.
  void keepAwake(bool on);

  /// The rest can stand on the lock screen.
  bool get canShowRest;

  /// Asks the lifter to allow that, where the system wants it. False: not allowed.
  Future<bool> allowRest();

  /// Puts the running rest there, in place of the one before; null takes it away.
  void showRest(RestNotice? notice);

  /// The core is in a browser, where a second tab cannot have the database.
  bool get isWeb;

  /// Gives the lifter a file: a download in a browser, the share sheet on a phone (to save
  /// it, send it, put it in a cloud). False when it was put away.
  Future<bool> shareFile(String name, Uint8List bytes, {required String type});

  /// The text of a file the lifter chooses. Null when none was chosen.
  Future<String?> pickTextFile();

  /// Opens a page in the browser.
  Future<void> openUrl(Uri url);

  /// Reads a public page. The only thing the app asks of the internet on its own is the
  /// newest version, and only when the lifter taps for it. Throws when it cannot.
  Future<String> fetch(Uri url);

  /// `android`, `ios`, `web`…
  String get system;

  /// Loads the page again, in a browser: after the other tab was closed. Does nothing on a
  /// phone.
  void reload();
}

/// Loads the prefs. [folder] is where a phone keeps them; a browser ignores it. With
/// [keep] off, a browser starts with no prefs and saves none.
Future<Device> openDevice(String? folder, {bool keep = true}) =>
    impl.openDevice(folder, keep: keep);
