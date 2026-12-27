import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:geolocator/geolocator.dart';
import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

import 'clips.dart';
import 'phone.dart';
import 'phone_shared.dart';

Phone openPhone() => Phone(
  photos: _BrowserPhotos(),
  location: PluginLocation(),
  background: _NoBackground(),
  files: PluginFiles(),
  clips: _BrowserClips(),
  newPlayer: () => PluginPlayer(VideoPlayerController.networkUrl),
);

/// Pictures in the browser's cache storage, which belongs to this site on this device.
class _BrowserPhotos with PluginPhotos implements PhotoFiles {
  static const _name = 'fittin-photos';

  Future<web.Cache> get _cache => web.window.caches.open(_name).toDart;

  static JSString _key(String id) => '/photos/${Uri.encodeComponent(id)}.jpg'.toJS;

  /// The browser's own camera is behind the same button as its files on a phone.
  @override
  bool get hasCamera => web.window.matchMedia('(pointer: coarse)').matches;

  @override
  Future<void> save(String id, Uint8List bytes) async {
    final cache = await _cache;
    await cache.put(_key(id), web.Response(bytes.toJS)).toDart;
  }

  @override
  Future<Uint8List?> read(String id) async {
    final found = await (await _cache).match(_key(id)).toDart;
    if (found == null) return null;
    return (await found.arrayBuffer().toDart).toDart.asUint8List();
  }

  @override
  Future<void> delete(String id) async => (await _cache).delete(_key(id)).toDart;

  @override
  Future<void> deleteAll() async => web.window.caches.delete(_name).toDart;
}

/// Like the photos. A video goes from the picker to the cache without being read as a whole.
class _BrowserClips with PluginClips implements ClipFiles {
  static const _name = 'fittin-clips';

  /// The addresses that were given out, so that a video is not held twice.
  final _open = <String, String>{};

  Future<web.Cache> get _cache => web.window.caches.open(_name).toDart;

  static JSString _key(String file) => '/clips/${Uri.encodeComponent(file)}'.toJS;

  @override
  bool get hasCamera => web.window.matchMedia('(pointer: coarse)').matches;

  @override
  Future<void> save(String file, PickedClip clip) async {
    final response = await web.window.fetch(clip.path.toJS).toDart;
    await (await _cache).put(_key(file), response).toDart;
    await drop(clip);
  }

  @override
  Future<Uri?> find(String file) async {
    if (_open[file] case final url?) return Uri.parse(url);
    final found = await (await _cache).match(_key(file)).toDart;
    if (found == null) return null;
    final url = web.URL.createObjectURL(await found.blob().toDart);
    return Uri.parse(_open[file] = url);
  }

  void _close(String file) {
    if (_open.remove(file) case final url?) web.URL.revokeObjectURL(url);
  }

  @override
  Future<void> delete(String file) async {
    _close(file);
    await (await _cache).delete(_key(file)).toDart;
  }

  @override
  Future<void> deleteAll() async {
    _open.keys.toList().forEach(_close);
    await web.window.caches.delete(_name).toDart;
  }

  @override
  Uri place(PickedClip clip) => Uri.parse(clip.path);

  @override
  Future<void> drop(PickedClip clip) async => web.URL.revokeObjectURL(clip.path);

  @override
  Future<ClipBytes?> read(String file) async {
    final found = await (await _cache).match(_key(file)).toDart;
    if (found == null) return null;
    final blob = await found.blob().toDart;
    Stream<List<int>> part(int from, int to) async* {
      yield (await blob.slice(from, to).arrayBuffer().toDart).toDart.asUint8List();
    }

    return ClipBytes(blob.size, (from, to) => inPieces(from, to, part));
  }

  /// The pieces go to the browser one by one, which keeps a large one out of the memory.
  static Future<web.Blob> _blob(Stream<List<int>> bytes, String type) async {
    final parts = <web.BlobPart>[];
    await for (final piece in bytes) {
      parts.add(web.Blob([Uint8List.fromList(piece).toJS].toJS));
    }
    return web.Blob(parts.toJS, web.BlobPropertyBag(type: type));
  }

  @override
  Future<void> saveBytes(String file, ClipBytes video) async {
    final blob = await _blob(
      video.read(0, video.length),
      // Browsers play a .mov as this, and nothing as `video/quicktime`.
      file.endsWith('.webm') ? 'video/webm' : 'video/mp4',
    );
    await (await _cache).put(_key(file), web.Response(blob)).toDart;
  }

  @override
  Future<void> givePack(
    Stream<List<int>> bytes, {
    required String name,
    required Rect origin,
  }) async {
    final url = web.URL.createObjectURL(await _blob(bytes, 'application/octet-stream'));
    web.HTMLAnchorElement()
      ..href = url
      ..download = name
      ..click();
    // The browser reads it after the click.
    Timer(const Duration(minutes: 5), () => web.URL.revokeObjectURL(url));
  }

  @override
  Future<void> give(String file, {required String name, required Rect origin}) async {
    final uri = await find(file);
    if (uri == null) return;
    web.HTMLAnchorElement()
      ..href = '$uri'
      ..download = name
      ..click();
  }
}

class _NoBackground implements BackgroundSupport {
  @override
  Future<BackgroundStatus?> status({bool askNotifications = false}) async => null;

  @override
  Future<bool> openSettings() async => false;
}

LocationSettings recordingSettings(RecordingNotice? notice) =>
    WebSettings(accuracy: LocationAccuracy.best, distanceFilter: 0, maximumAge: Duration.zero);

bool get locationInBackground => false;
bool get locationSupported => true;
bool get hasShareSheet => false;

Future<bool> saveFile(String name, String mime, Uint8List bytes) async {
  final url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime)));
  web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..click();
  web.URL.revokeObjectURL(url);
  return true;
}
