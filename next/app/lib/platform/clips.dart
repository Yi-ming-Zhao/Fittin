/// Videos of sets: their files and the player, each behind an interface like the rest of
/// the phone.
library;

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import 'clip_pack.dart';

export 'clip_pack.dart' show ClipBytes;

/// A video the lifter recorded or chose, still where the system put it.
class PickedClip {
  const PickedClip({required this.name, required this.bytes, required this.path});

  final String name;
  final int bytes;

  /// A path on a phone, a `blob:` address in a browser.
  final String path;
}

/// The videos the app keeps. They never leave the device by themselves.
abstract interface class ClipFiles {
  bool get hasCamera;

  /// Null when the lifter closed the camera or the list. Throws `PhotoDenied`.
  Future<PickedClip?> pick({required bool camera});

  /// Copies the video to the files of the app under the name [file].
  Future<void> save(String file, PickedClip clip);

  /// Where a [ClipPlayer] finds it. Null when the file is gone.
  Future<Uri?> find(String file);
  Future<void> delete(String file);
  Future<void> deleteAll();

  /// Where a [ClipPlayer] finds a video that is not kept, and how to let go of it.
  Uri place(PickedClip clip);
  Future<void> drop(PickedClip clip);

  /// A video the app keeps, to be read piece by piece. Null when the file is gone.
  Future<ClipBytes?> read(String file);

  /// Keeps a video that comes out of a file with videos.
  Future<void> saveBytes(String file, ClipBytes video);

  /// A file with videos, which the lifter chooses. Null for none.
  Future<ClipBytes?> pickPack();

  /// Gives a file with videos away, like [give].
  Future<void> givePack(Stream<List<int>> bytes, {required String name, required Rect origin});

  /// Gives a copy away under [name]: the share sheet on a phone, a download in a browser.
  Future<void> give(String file, {required String name, required Rect origin});
}

/// Plays one video.
abstract class ClipPlayer extends ChangeNotifier {
  /// Reads the video and shows its first picture. Throws when it cannot be played.
  Future<void> open(Uri uri);

  Duration get length;
  Duration get position;
  bool get playing;

  /// Width by height.
  double get aspect;

  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
  Future<void> setSpeed(double speed);
  Future<void> mute();

  /// The picture.
  Widget view();
}

/// [make]: a file on a phone, an address in a browser.
class PluginPlayer extends ClipPlayer {
  PluginPlayer(this.make);

  final VideoPlayerController Function(Uri uri) make;
  VideoPlayerController? _player;
  bool _closed = false;

  VideoPlayerValue get _value => _player?.value ?? const VideoPlayerValue.uninitialized();

  @override
  Future<void> open(Uri uri) async {
    final player = _player = make(uri);
    await player.initialize();
    if (_closed) return player.dispose();
    player.addListener(notifyListeners);
    notifyListeners();
  }

  @override
  Duration get length => _value.duration;
  @override
  Duration get position => _value.position;
  @override
  bool get playing => _value.isPlaying;
  @override
  double get aspect => _value.isInitialized ? _value.aspectRatio : 9 / 16;

  @override
  Future<void> play() async => _player?.play();
  @override
  Future<void> pause() async => _player?.pause();
  @override
  Future<void> seek(Duration to) async => _player?.seekTo(to);
  @override
  Future<void> setSpeed(double speed) async => _player?.setPlaybackSpeed(speed);
  @override
  Future<void> mute() async => _player?.setVolume(0);

  @override
  Widget view() => _player == null ? const SizedBox.shrink() : VideoPlayer(_player!);

  @override
  void dispose() {
    _closed = true;
    _player?.dispose();
    super.dispose();
  }
}
