import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'pick_file.dart';
import 'platform.dart';

const _key = 'fittin.prefs';

Future<Device> openDevice(String? folder, {bool keep = true}) async {
  var prefs = <String, Object?>{};
  if (!keep) return _WebDevice(prefs, keep: false);
  try {
    final text = web.window.localStorage.getItem(_key);
    if (text != null) prefs = (jsonDecode(text) as Map).cast<String, Object?>();
  } on Object {
    // Blocked storage or broken prefs: start with none.
  }
  return _WebDevice(prefs);
}

class _WebDevice implements Device {
  _WebDevice(this.prefs, {this.keep = true});

  final bool keep;

  @override
  final Map<String, Object?> prefs;
  web.AudioContext? _audio;
  web.WakeLockSentinel? _wake;
  bool _wantAwake = false;

  @override
  void savePrefs() {
    if (!keep) return;
    try {
      web.window.localStorage.setItem(_key, jsonEncode(prefs));
    } on Object {
      // Private mode or a full disk: the prefs last until the page is closed.
    }
  }

  @override
  void unlockSound() {
    try {
      final audio = _audio ??= web.AudioContext();
      // The answer is handled, so a page that goes away before it does not report an error.
      if (audio.state == 'suspended') audio.resume().toDart.ignore();
    } on Object {
      _audio = null;
    }
  }

  @override
  void beep() {
    final audio = _audio;
    if (audio == null) return;
    try {
      for (final offset in [0.0, 0.25]) {
        final at = audio.currentTime + offset;
        final tone = audio.createOscillator()..frequency.value = 880;
        final gain = audio.createGain();
        gain.gain
          ..setValueAtTime(0.0001, at)
          ..exponentialRampToValueAtTime(0.25, at + 0.02)
          ..exponentialRampToValueAtTime(0.0001, at + 0.2);
        tone.connect(gain);
        gain.connect(audio.destination);
        tone
          ..start(at)
          ..stop(at + 0.22);
      }
    } on Object {
      // No sound allowed: the bar still turns.
    }
  }

  @override
  void vibrate() {
    try {
      web.window.navigator.vibrate(<JSNumber>[200.toJS, 100.toJS, 200.toJS].toJS);
    } on Object {
      // Not every browser can.
    }
  }

  @override
  void keepAwake(bool on) {
    _wantAwake = on;
    if (!on) {
      _wake?.release().toDart.ignore();
      _wake = null;
      return;
    }
    if (_wake != null) return;
    try {
      web.window.navigator.wakeLock.request('screen').toDart.then((sentinel) {
        if (_wantAwake) {
          _wake = sentinel;
        } else {
          sentinel.release().toDart.ignore();
        }
      }, onError: (Object _) {}).ignore();
    } on Object {
      // Not supported here.
    }
  }

  /// A page cannot count on a lock screen.
  @override
  bool get canShowRest => false;

  @override
  Future<bool> allowRest() async => false;

  @override
  void showRest(RestNotice? notice) {}

  @override
  Future<bool> shareFile(String name, Uint8List bytes, {required String type}) async {
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: type));
    final url = web.URL.createObjectURL(blob);
    final link = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = name;
    web.document.body?.append(link);
    link
      ..click()
      ..remove();
    // The browser reads it after this turn.
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    return true;
  }

  @override
  Future<String?> pickTextFile() => pickText();

  @override
  Future<void> openUrl(Uri url) async => web.window.open('$url', '_blank', 'noopener');

  @override
  Future<String> fetch(Uri url) async {
    final response = await web.window.fetch('$url'.toJS).toDart;
    if (!response.ok) throw StateError('answered ${response.status}');
    return (await response.text().toDart).toDart;
  }

  @override
  String get system => 'web';

  @override
  bool get isWeb => true;

  @override
  void reload() => web.window.location.reload();
}
