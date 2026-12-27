/// The videos of the workouts that are on the screen: read once for a workout, and kept
/// right while one is added, marked or deleted. What a set may have, the core decides.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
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

  /// The part to play: both, or neither for the whole video.
  Future<SetClip?> mark(SetClip clip, double? from, double? to) async {
    final marked = SetClip(
      id: clip.id,
      workout: clip.workout,
      set: clip.set,
      at: clip.at,
      file: clip.file,
      bytes: clip.bytes,
      seconds: clip.seconds,
      from: from,
      to: to,
    );
    final clips = await app.attempt(() => app.core.saveSetClip(marked));
    if (clips == null) return null;
    _show(clip.workout, clips);
    return marked;
  }

  Future<bool> delete(SetClip clip) async {
    final left = await app.attempt(() => app.core.deleteSetClip(clip.id));
    if (left == null) return false;
    _show(clip.workout, left);
    await app.phone.clips.delete(clip.file).catchError((Object _) {});
    return true;
  }
}
