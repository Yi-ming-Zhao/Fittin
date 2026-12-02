import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import '../domain/set_clip_backup.dart';

Future<File> _file(String id) async {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) {
    throw FormatException('Invalid clip');
  }
  final d = await getApplicationSupportDirectory();
  return File('${d.path}/set-clips/$id.mp4');
}

final _writers = <String>{};
Future<void> _locked(String id, Future<void> Function(File) action) async {
  final to = await _file(id);
  await to.parent.create(recursive: true);
  if (Platform.isIOS) {
    await const MethodChannel(
      'fittin/gym-display',
    ).invokeMethod<void>('protectClips');
  }
  if (!_writers.add(id)) throw StateError('Clip busy');
  try {
    final handle = await File('${to.path}.lock').open(mode: FileMode.append);
    try {
      await handle.lock(FileLock.blockingExclusive);
      await action(to);
    } finally {
      await handle.close();
    }
  } finally {
    _writers.remove(id);
  }
}

Future<bool> hasSetClip(String id) async => (await _file(id)).exists();

// Never delete a library import. The capture UI passes only files returned by
// its own camera controller, and this guard additionally confines cleanup to
// the application cache or process temporary directory.
Future<void> discardCameraScratch(XFile file) async {
  try {
    final f = File(file.path);
    final resolved = await f.resolveSymbolicLinks();
    for (final dir in [await getTemporaryDirectory(), Directory.systemTemp]) {
      final base = await dir.resolveSymbolicLinks();
      if (resolved.startsWith('$base${Platform.pathSeparator}')) {
        await f.delete();
        return;
      }
    }
  } on FileSystemException {
    // The operating system may have already reclaimed the temporary file.
  } on MissingPluginException {
    return;
  }
}

Future<double?> clipFrameRate(String id) async {
  if (!Platform.isAndroid && !Platform.isIOS) return null;
  try {
    final n = await const MethodChannel(
      'fittin/gym-display',
    ).invokeMethod<num>('clipFrameRate', {'id': id});
    return n != null && n.isFinite && n > 0 && n <= 1000 ? n.toDouble() : null;
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

Future<Set<String>> storedClipIds(Set<String> candidates) async {
  if (candidates.isEmpty) return {};
  final directory = (await _file(candidates.first)).parent;
  final found = <String>{};
  if (await directory.exists()) {
    await for (final file in directory.list(followLinks: false)) {
      if (file is! File) continue;
      final name = file.uri.pathSegments.last;
      if (name.endsWith('.mp4')) {
        final id = name.substring(0, name.length - 4);
        if (candidates.contains(id)) found.add(id);
      }
    }
  }
  return found;
}

Future<SetClipBackup?> backupSetClip(
  String id, {
  int maxBytes = SetClipBackup.maxVideo,
}) async {
  final f = await _file(id);
  if (!await f.exists()) return null;
  if (await f.length() > maxBytes) {
    throw const FormatException('Archive too large');
  }
  final bytes = await f.readAsBytes();
  final mime = bytes.length >= 4 && bytes[0] == 0x1a && bytes[1] == 0x45
      ? 'video/webm'
      : bytes.length >= 12 &&
            ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'qt  '
      ? 'video/quicktime'
      : 'video/mp4';
  return SetClipBackup(
    bytes,
    mime,
    await clipNotes(id, 'notes'),
    await clipNotes(id, 'marks'),
  );
}

Future<XFile?> selectSetBackup() => openFile(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: 'Fittin clip',
      extensions: ['fittinclip'],
      mimeTypes: ['application/octet-stream'],
      uniformTypeIdentifiers: ['public.data'],
    ),
  ],
);
Future<XFile?> selectHistoryBackup() => openFile(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: 'Fittin history',
      extensions: ['fittinbackup'],
      mimeTypes: ['application/octet-stream'],
      uniformTypeIdentifiers: ['public.data'],
    ),
  ],
);
Future<void> saveSetClip(
  String id,
  XFile source, {
  List<String> notes = const [],
  List<String> marks = const [],
}) => _locked(id, (to) async {
  if (await to.exists()) throw StateError('Set already has a clip');
  final staging = File(
    '${to.path}.${DateTime.now().microsecondsSinceEpoch}.part',
  );
  try {
    await source.saveTo(staging.path);
    // The movie is the commit marker. A crash before rename leaves no visible
    // clip; a retry always replaces both annotation lists before publication.
    await writeClipNotes(id, 'notes', notes);
    await writeClipNotes(id, 'marks', marks);
    await staging.rename(to.path);
  } finally {
    if (await staging.exists()) await staging.delete();
  }
});

Future<XFile?> selectLocalSetVideo() => openFile(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: 'Video',
      extensions: ['mp4', 'mov', 'm4v', 'webm'],
      mimeTypes: ['video/*'],
      uniformTypeIdentifiers: ['public.movie'],
    ),
  ],
);

Future<({VideoPlayerController player, void Function() release})?> openSetClip(
  String id,
) async {
  final file = await _file(id);
  if (!await file.exists()) return null;
  return (
    player: VideoPlayerController.file(
      file,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    ),
    release: () {},
  );
}

Future<void> deleteSetClip(String id) => _locked(id, (file) async {
  if (await file.exists()) await file.delete();
  await writeClipNotes(id, 'notes', []);
  await writeClipNotes(id, 'marks', []);
});

Future<({VideoPlayerController player, void Function() release})>
compareSetClip(XFile source) async => (
  player: VideoPlayerController.file(
    File(source.path),
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  ),
  release: () {},
);
Future<List<String>> clipNotes(String id, String kind) async {
  final file = File(
    '${(await _file(id)).path}.${kind == 'marks' ? 'marks' : 'notes'}.json',
  );
  return await file.exists()
      ? List<String>.from(jsonDecode(await file.readAsString()))
      : [];
}

Future<void> writeClipNotes(String id, String kind, List<String> data) async {
  final file = File(
    '${(await _file(id)).path}.${kind == 'marks' ? 'marks' : 'notes'}.json',
  );
  if (data.isEmpty) {
    if (await file.exists()) await file.delete();
    return;
  }
  final temp = File(
    '${file.path}.${DateTime.now().microsecondsSinceEpoch}.part',
  );
  try {
    await temp.writeAsString(jsonEncode(data), flush: true);
    await temp.rename(file.path);
  } finally {
    if (await temp.exists()) await temp.delete();
  }
}
