import 'dart:js_interop';
import 'dart:typed_data';

import 'package:geolocator/geolocator.dart';
import 'package:web/web.dart' as web;

import 'phone.dart';
import 'phone_shared.dart';

Phone openPhone() => Phone(
  photos: _BrowserPhotos(),
  location: PluginLocation(),
  background: _NoBackground(),
  files: PluginFiles(),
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
