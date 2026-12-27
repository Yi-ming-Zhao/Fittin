/// The videos of the workouts that are on the screen: read once for a workout, and kept
/// right while one is added, marked or deleted. What a set may have, the core decides.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../platform/clip_pack.dart';
import '../../platform/clips.dart';

extension ClipCore on Core {
  Future<List<SetClip>> setClips(String workout) async =>
      (await ask(RequestSetClips(workout: workout)) as ResponseSetClips).value;

  Future<List<SetClip>> saveSetClip(SetClip clip) async =>
      (await ask(RequestSaveSetClip(clip: clip)) as ResponseSetClips).value;

  Future<List<SetClip>> deleteSetClip(String id) async =>
      (await ask(RequestDeleteSetClip(id: id)) as ResponseSetClips).value;

  Future<List<String>> looseClips() async =>
      (await ask(const RequestLooseClips()) as ResponseLooseClips).value;

  Future<double?> clipAngle(double aspect, List<ClipPoint> points) async =>
      (await ask(RequestClipAngle(aspect: aspect, points: points)) as ResponseClipAngle).value;

  Future<List<ClipHead>> clipHeads([String? id]) async =>
      (await ask(RequestClipHeads(id: id)) as ResponseClipHeads).value;

  Future<List<FoundClip>> findClips(List<String> heads, {ClipPlace? into}) async => (await ask(
    RequestFindClips(heads: heads, into: into, id: newId()),
  ) as ResponseFoundClips).value;
}

class SetClips extends ChangeNotifier {
  SetClips._(this.app) {
    unawaited(_sweep());
  }

  static final _all = Expando<SetClips>();

  /// The one of an app.
  static SetClips of(AppState app) => _all[app] ??= SetClips._(app);

  final AppState app;
  final _workouts = <String, List<SetClip>>{};
  final _asked = <String>{};
  int _version = 0;

  /// The files of what was deleted for good since the last time.
  Future<void> _sweep() async {
    try {
      for (final file in await app.core.looseClips()) {
        await app.phone.clips.delete(file);
      }
    } on Object {
      // The next start of the app tries again.
    }
  }

  /// The video of a set; null while it is not known, and when there is none.
  SetClip? find(String workout, String set) {
    // Everything was deleted, or another account is here.
    if (_version != app.bodyVersion) {
      _version = app.bodyVersion;
      _asked.clear();
    }
    if (_asked.add(workout)) unawaited(_read(workout));
    for (final clip in _workouts[workout] ?? const <SetClip>[]) {
      if (clip.set == set) return clip;
    }
    return null;
  }

  Future<void> _read(String workout) async {
    try {
      _show(workout, await app.core.setClips(workout));
    } on Object {
      _asked.remove(workout);
    }
  }

  void _show(String workout, List<SetClip> clips) {
    _workouts[workout] = clips;
    notifyListeners();
  }

  /// Keeps a video for a set. False when it cannot be played or not be kept.
  Future<bool> keep(String workout, String set, PickedClip picked) async {
    final id = newId(), files = app.phone.clips;
    final end = picked.name.split('.').last.toLowerCase();
    final kind = const {'mp4', 'mov', 'm4v', 'webm', '3gp', 'mkv'}.contains(end) ? end : 'mp4';
    final file = '$id.$kind';
    final player = app.phone.newPlayer();
    // The file first, so that the core never knows of a video that is not there.
    try {
      await files.save(file, picked);
      await player.open((await files.find(file))!);
      final clip = SetClip(
        id: id,
        workout: workout,
        set: set,
        at: app.nowMs(),
        file: file,
        bytes: picked.bytes.toDouble(),
        seconds: player.length.inMilliseconds / 1000,
        aspect: player.aspect,
        notes: const [],
      );
      _show(workout, await app.core.saveSetClip(clip));
      return true;
    } on Object {
      await files.delete(file).catchError((Object _) {});
      return false;
    } finally {
      player.dispose();
    }
  }

  /// Saves what the lifter changed: the part to play, the notes.
  Future<SetClip?> change(SetClip clip) async {
    final clips = await app.attempt(() => app.core.saveSetClip(clip));
    if (clips == null) return null;
    _show(clip.workout, clips);
    return clips.firstWhere((one) => one.id == clip.id);
  }

  /// Gives a file away with [clip] and its notes, or with all videos. How many are in it.
  Future<int> pack({SetClip? clip, required String name, required Rect origin}) async {
    final files = app.phone.clips, packed = <PackedClip>[];
    for (final head in await app.core.clipHeads(clip?.id)) {
      final video = await files.read(head.file);
      // The words say how long it is.
      if (video != null && video.length == head.bytes) {
        packed.add((words: head.text, video: video));
      }
    }
    if (packed.isNotEmpty) await files.givePack(packClips(packed), name: name, origin: origin);
    return packed.length;
  }

  /// Brings the videos of a [file] back, each to its set or the only one to [into]. What
  /// became of them, in their order. Throws a [FormatException] for a file without videos.
  Future<List<ClipFound>> unpack(ClipBytes file, {ClipPlace? into}) async {
    final packed = await openClips(file);
    final found = await app.core.findClips([for (final one in packed) one.words], into: into);
    for (final (i, one) in found.indexed) {
      if (one.clip case final clip?) await _bringBack(clip, packed[i].video);
    }
    return [for (final one in found) one.found];
  }

  Future<void> _bringBack(SetClip clip, ClipBytes video) async {
    final files = app.phone.clips;
    var (seconds, aspect) = (clip.seconds, clip.aspect);
    try {
      await files.saveBytes(clip.file, video);
      if (seconds == 0) {
        // 1.7 did not write it down.
        final player = app.phone.newPlayer();
        try {
          await player.open((await files.find(clip.file))!);
          (seconds, aspect) = (player.length.inMilliseconds / 1000, player.aspect);
        } finally {
          player.dispose();
        }
      }
      final kept = clip.copyWith(bytes: video.length.toDouble(), seconds: seconds, aspect: aspect);
      _show(clip.workout, await app.core.saveSetClip(kept));
    } on Object {
      await files.delete(clip.file).catchError((Object _) {});
      rethrow;
    }
  }

  Future<bool> delete(SetClip clip) async {
    final left = await app.attempt(() => app.core.deleteSetClip(clip.id));
    if (left == null) return false;
    _show(clip.workout, left);
    await app.phone.clips.delete(clip.file).catchError((Object _) {});
    return true;
  }
}
