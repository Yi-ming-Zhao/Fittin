import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import 'clips.dart';
import 'phone.dart';
import 'phone_shared.dart';

Phone openPhone() => Phone(
  photos: _FilePhotos(),
  location: PluginLocation(),
  background: _AndroidBackground(),
  files: PluginFiles(),
  clips: _FileClips(),
  newPlayer: () => PluginPlayer((uri) => VideoPlayerController.file(File.fromUri(uri))),
);

class _FilePhotos with PluginPhotos implements PhotoFiles {
  Future<Directory> get _folder async =>
      Directory('${(await getApplicationSupportDirectory()).path}/photos');

  Future<File> _file(String id) async {
    final folder = await _folder;
    await folder.create(recursive: true);
    return File('${folder.path}/$id.jpg');
  }

  @override
  bool get hasCamera => Platform.isAndroid || Platform.isIOS;

  @override
  Future<void> save(String id, Uint8List bytes) async {
    final file = await _file(id);
    // Under another name first, so a kill in the middle leaves no half picture.
    final next = await File('${file.path}.new').writeAsBytes(bytes, flush: true);
    await next.rename(file.path);
  }

  @override
  Future<Uint8List?> read(String id) async {
    final file = await _file(id);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String id) async {
    final file = await _file(id);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> deleteAll() async {
    final folder = await _folder;
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}

class _FileClips with PluginClips implements ClipFiles {
  Future<Directory> get _folder async =>
      Directory('${(await getApplicationSupportDirectory()).path}/clips');

  Future<File> _file(String name) async => File('${(await _folder).path}/$name');

  @override
  bool get hasCamera => Platform.isAndroid || Platform.isIOS;

  @override
  Future<void> save(String file, PickedClip clip) async {
    final to = await _file(file);
    await to.parent.create(recursive: true);
    // Under another name first, so a kill in the middle leaves no half video.
    final next = await File(clip.path).copy('${to.path}.new');
    await next.rename(to.path);
    await drop(clip);
  }

  @override
  Future<Uri?> find(String file) async {
    final found = await _file(file);
    return await found.exists() ? found.uri : null;
  }

  @override
  Future<void> delete(String file) async {
    final gone = await _file(file);
    if (await gone.exists()) await gone.delete();
  }

  @override
  Future<void> deleteAll() async {
    final folder = await _folder;
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  @override
  Uri place(PickedClip clip) => Uri.file(clip.path);

  @override
  Future<void> drop(PickedClip clip) async {
    // On a phone it is the picker's own copy.
    if (hasCamera) await File(clip.path).delete().catchError((Object _) => File(clip.path));
  }

  @override
  Future<ClipBytes?> read(String file) async {
    final found = await _file(file);
    if (!await found.exists()) return null;
    return ClipBytes(await found.length(), found.openRead);
  }

  @override
  Future<void> saveBytes(String file, ClipBytes video) async {
    final to = await _file(file);
    await to.parent.create(recursive: true);
    final next = File('${to.path}.new');
    await video.read(0, video.length).pipe(next.openWrite());
    await next.rename(to.path);
  }

  @override
  Future<void> givePack(
    Stream<List<int>> bytes, {
    required String name,
    required Rect origin,
  }) async {
    // The last one is deleted now: the app it was given to may have read it late.
    final folder = Directory('${(await getTemporaryDirectory()).path}/clip-pack');
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    final file = File('${folder.path}/$name');
    await bytes.pipe(file.openWrite());
    await _giveFile(file.path, name, origin);
  }

  @override
  Future<void> give(String file, {required String name, required Rect origin}) async =>
      _giveFile((await _file(file)).path, name, origin);

  Future<void> _giveFile(String path, String name, Rect origin) async {
    if (!hasShareSheet) {
      final place = await getSaveLocation(suggestedName: name);
      if (place != null) await File(path).copy(place.path);
      return;
    }
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path)], fileNameOverrides: [name], sharePositionOrigin: origin),
    );
  }
}

/// `android/app/src/main/kotlin/.../MainActivity.kt`: as in 1.6. Nothing is asked for
/// silently, and nobody is made to give up saving battery.
class _AndroidBackground implements BackgroundSupport {
  static const _channel = MethodChannel('fittin/cardio-background');

  bool get _supported => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<BackgroundStatus?> status({bool askNotifications = false}) async {
    if (!_supported) return null;
    try {
      final value = await _channel.invokeMapMethod<String, dynamic>(
        askNotifications ? 'requestNotification' : 'status',
      );
      if (value == null) return null;
      return BackgroundStatus(
        notifications: value['notificationsEnabled'] == true,
        batteryUnrestricted: value['batteryUnrestricted'] == true,
        powerSaver: value['powerSaveMode'] == true,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> openSettings() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

LocationSettings recordingSettings(RecordingNotice? notice) {
  if (defaultTargetPlatform == TargetPlatform.android) {
    return AndroidSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      // The core decides what is a step.
      distanceFilter: 0,
      forceLocationManager: true,
      intervalDuration: const Duration(seconds: 1),
      foregroundNotificationConfig: notice == null
          ? null
          : ForegroundNotificationConfig(
              notificationTitle: notice.title,
              notificationText: notice.text,
              notificationChannelName: notice.channel,
              notificationIcon: const AndroidResource(name: 'ic_stat_running'),
              enableWakeLock: true,
              setOngoing: true,
            ),
    );
  }
  return AppleSettings(
    accuracy: LocationAccuracy.bestForNavigation,
    activityType: ActivityType.fitness,
    distanceFilter: 0,
    pauseLocationUpdatesAutomatically: false,
    showBackgroundLocationIndicator: notice != null,
    allowBackgroundLocationUpdates: notice != null,
  );
}

bool get locationInBackground => true;

bool get locationSupported => Platform.isAndroid || Platform.isIOS;

/// Phones have a share sheet; a computer asks where to save.
bool get hasShareSheet => Platform.isAndroid || Platform.isIOS;

Future<bool> saveFile(String name, String mime, Uint8List bytes) async {
  final place = await getSaveLocation(suggestedName: name);
  if (place == null) return false;
  await XFile.fromData(bytes, mimeType: mime, name: name).saveTo(place.path);
  return true;
}
