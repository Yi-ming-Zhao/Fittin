import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'package:file_selector/file_selector.dart';
import 'package:video_player/video_player.dart';
import '../domain/set_clip_backup.dart';
import '../domain/strength_archive.dart';

Future<void> discardCameraScratch(XFile file) async {}

// Synthetic cache keys are local lookup keys, never URLs fetched from a server.
JSString _key(String id) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) {
    throw FormatException('Invalid clip');
  }
  return '${web.window.location.origin}/__private_set_clips__/$id'.toJS;
}

Future<web.Cache> _cache() =>
    web.window.caches.open('fittin-local-set-clips-v1').toDart;
Future<bool> hasSetClip(String id) async =>
    (await (await _cache()).match(_key(id)).toDart) != null;
Future<Set<String>> storedClipIds(Set<String> candidates) async {
  if (candidates.isEmpty) return {};
  final requests = (await (await _cache()).keys().toDart).toDart;
  return {
    for (final r in requests)
      if (candidates.contains(Uri.parse(r.url).pathSegments.last))
        Uri.parse(r.url).pathSegments.last,
  };
}

Future<SetClipBackup?> backupSetClip(
  String id, {
  int maxBytes = SetClipBackup.maxVideo,
}) async {
  final resp = await (await _cache()).match(_key(id)).toDart;
  if (resp == null) return null;
  final blob = await resp.blob().toDart;
  if (blob.size > maxBytes) throw const FormatException('Archive too large');
  final bytes = (await blob.arrayBuffer().toDart).toDart.asUint8List();
  return SetClipBackup(
    bytes,
    blob.type.startsWith('video/') ? blob.type : 'video/mp4',
    await clipNotes(id, 'notes'),
    await clipNotes(id, 'marks'),
  );
}

Future<void> _locked(String id, Future<void> Function() action) async {
  await web.window.navigator.locks
      .request('fittin:set-clip:$id', ((web.Lock _) => action().toJS).toJS)
      .toDart;
}

Future<void> saveSetClip(
  String id,
  XFile source, {
  List<String> notes = const [],
  List<String> marks = const [],
}) => _locked(id, () async {
  if (await hasSetClip(id)) throw StateError('Set already has a clip');
  final bytes = await source.readAsBytes();
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: source.mimeType ?? 'video/mp4'),
  );
  await writeClipNotes(id, 'notes', notes);
  await writeClipNotes(id, 'marks', marks);
  await (await _cache()).put(_key(id), web.Response(blob)).toDart;
});

Future<({VideoPlayerController player, void Function() release})?> openSetClip(
  String id,
) async {
  final response = await (await _cache()).match(_key(id)).toDart;
  if (response == null) return null;
  final blob = await response.blob().toDart;
  final url = web.URL.createObjectURL(blob);
  return (
    player: VideoPlayerController.networkUrl(Uri.parse(url)),
    release: () => web.URL.revokeObjectURL(url),
  );
}

Future<void> deleteSetClip(String id) => _locked(id, () async {
  await (await _cache()).delete(_key(id)).toDart;
  await writeClipNotes(id, 'notes', []);
  await writeClipNotes(id, 'marks', []);
});

Future<({VideoPlayerController player, void Function() release})>
compareSetClip(XFile source) async {
  final bytes = await source.readAsBytes();
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: source.mimeType ?? 'video/mp4'),
  );
  final url = web.URL.createObjectURL(blob);
  return (
    player: VideoPlayerController.networkUrl(Uri.parse(url)),
    release: () => web.URL.revokeObjectURL(url),
  );
}

JSString _noteKey(String id, String kind) =>
    '${_key(id).toDart}.${kind == 'marks' ? 'marks' : 'notes'}'.toJS;
Future<List<String>> clipNotes(String id, String kind) async {
  final resp = await (await _cache()).match(_noteKey(id, kind)).toDart;
  if (resp == null) return [];
  return List<String>.from(jsonDecode((await resp.text().toDart).toDart));
}

Future<void> writeClipNotes(String id, String kind, List<String> data) async {
  final cache = await _cache(), key = _noteKey(id, kind);
  if (data.isEmpty) {
    await cache.delete(key).toDart;
    return;
  }
  await cache.put(key, web.Response(jsonEncode(data).toJS)).toDart;
}

Future<XFile?> selectLocalSetVideo() => _pick(false);
Future<XFile?> selectSetBackup() => _pick(true);
Future<XFile?> selectHistoryBackup() => _pick(true, history: true);
Future<XFile?> _pick(bool backup, {bool history = false}) {
  final picker = web.HTMLInputElement()
    ..type = 'file'
    ..accept = history
        ? '.fittinbackup'
        : backup
        ? '.fittinclip'
        : 'video/*,.mp4,.webm,.mov,.m4v';
  final result = Completer<XFile?>();
  picker.style.display = 'none';
  web.document.body!.appendChild(picker);
  picker.addEventListener(
    'cancel',
    ((web.Event _) {
      picker.remove();
      if (!result.isCompleted) result.complete(null);
    }).toJS,
  );
  picker.addEventListener(
    'change',
    ((web.Event _) {
      final file = picker.files?.item(0);
      picker.remove();
      if (file == null) {
        if (!result.isCompleted) result.complete(null);
        return;
      }
      if (file.size >
          (history
              ? StrengthArchive.limit
              : backup
              ? SetClipBackup.maxSize
              : SetClipBackup.maxVideo)) {
        result.completeError(const FormatException('Video too large'));
        return;
      }
      result.complete(
        file.arrayBuffer().toDart.then(
          (data) => XFile.fromData(
            data.toDart.asUint8List(),
            mimeType: file.type,
            name: file.name,
          ),
        ),
      );
    }).toJS,
  );
  picker.click();
  return result.future;
}

/// Browsers do not expose an encoded track's nominal frame rate.
Future<double?> clipFrameRate(String id) async => null;
