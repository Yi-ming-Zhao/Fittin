import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'pick_file.dart';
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
  Future<bool> shareFile(String name, Uint8List bytes, {required String type}) async {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    try {
      final result = await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path, mimeType: type)]),
      );
      return result.status != ShareResultStatus.dismissed;
    } finally {
      // The other app has its own copy by now, or never asked for one.
      file.delete().ignore();
    }
  }

  @override
  Future<String?> pickTextFile() => pickText();

  @override
  Future<void> openUrl(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

  @override
  Future<String> fetch(Uri url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final response = await (await client.getUrl(url)).close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('answered ${response.statusCode}', uri: url);
      }
      return await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
    } finally {
      client.close(force: true);
    }
  }

  @override
  String get system => Platform.operatingSystem;

  @override
  bool get isWeb => false;

  @override
  void reload() {}
}
