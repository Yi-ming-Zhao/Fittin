import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'platform.dart';

Future<Device> openDevice(String? folder, {bool keep = true}) async {
  final file = folder == null ? null : File('$folder/prefs.json');
  var prefs = <String, Object?>{};
  try {
    if (file != null && file.existsSync()) {
      prefs = (jsonDecode(await file.readAsString()) as Map).cast<String, Object?>();
    }
  } on Object {
    // Broken prefs only lose the theme and the timer; training data is in the core.
  }
  return _NativeDevice(file, prefs);
}

class _NativeDevice implements Device {
  _NativeDevice(this._file, this.prefs);

  final File? _file;
  @override
  final Map<String, Object?> prefs;

  @override
  void savePrefs() {
    final file = _file;
    if (file == null) return;
    final text = jsonEncode(prefs);
    // Written to a new file first, so a kill in the middle keeps the old one.
    final next = File('${file.path}.new');
    next.writeAsString(text, flush: true).then((_) => next.rename(file.path)).ignore();
  }

  @override
  void unlockSound() {}

  @override
  void beep() => SystemSound.play(SystemSoundType.alert);

  @override
  void vibrate() => HapticFeedback.heavyImpact();

  @override
  void keepAwake(bool on) {}

  @override
  bool get isWeb => false;

  @override
  void reload() {}
}
