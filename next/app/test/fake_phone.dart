// The parts of a phone that body and cardio use, in the hands of a test.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fittin/platform/clips.dart';
import 'package:fittin/platform/map_pictures.dart';
import 'package:fittin/platform/phone.dart';
import 'package:flutter/widgets.dart';

/// A picture of one pixel.
final onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGD4DwABBAEAX+XDSwAAAABJRU5ErkJggg==',
);

class FakePhotos implements PhotoFiles {
  final files = <String, Uint8List>{};

  /// What the picker brings; null: the lifter closes it.
  Uint8List? next = onePixel;
  bool denied = false;

  /// Which way each photo was asked for: true for the camera.
  final asked = <bool>[];

  @override
  bool hasCamera = true;

  @override
  Future<Uint8List?> pick({required bool camera}) async {
    asked.add(camera);
    if (denied) throw PhotoDenied(camera: camera);
    return next;
  }

  @override
  Future<void> save(String id, Uint8List bytes) async => files[id] = bytes;

  @override
  Future<Uint8List?> read(String id) async => files[id];

  @override
  Future<void> delete(String id) async => files.remove(id);

  @override
  Future<void> deleteAll() async => files.clear();
}

class FakeLocation implements LocationSource {
  /// Why there are no positions, before the lifter is asked and after.
  LocationProblem? problem, problemAfterAsking;
  StreamController<LocationFix>? _stream;
  final notices = <RecordingNotice?>[];
  int settingsOpened = 0;

  bool get listening => _stream?.hasListener ?? false;

  /// Sends a position so many metres east of a point on the equator, now.
  void send(double metres, {double accuracy = 5}) => _stream!.add(
    LocationFix(
      lat: 0,
      lon: metres / 111195.08,
      at: DateTime.now().millisecondsSinceEpoch.toDouble(),
      accuracy: accuracy,
    ),
  );

  void fail() => _stream!.addError(StateError('no more positions'));

  @override
  bool inBackground = true;

  @override
  Future<LocationProblem?> check({required bool ask}) async => ask ? problemAfterAsking : problem;

  @override
  Stream<LocationFix> positions({RecordingNotice? notice}) {
    notices.add(notice);
    return (_stream = StreamController<LocationFix>()).stream;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}

class FakeBackground implements BackgroundSupport {
  BackgroundStatus? now;
  int settingsOpened = 0;

  @override
  Future<BackgroundStatus?> status({bool askNotifications = false}) async => now;

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}

class FakeFiles implements SharedFiles {
  ({String name, Uint8List bytes})? next;
  final given = <({String name, String mime, String text})>[];

  void choose(String name, String text) => next = (name: name, bytes: utf8.encode(text));

  @override
  Future<({String name, Uint8List bytes})?> pick(List<String> extensions) async => next;

  @override
  Future<bool> give({
    required String name,
    required String mime,
    required Uint8List bytes,
    required Rect origin,
  }) async {
    given.add((name: name, mime: mime, text: utf8.decode(bytes)));
    return true;
  }
}

class FakeMaps implements MapPictures {
  @override
  bool available = false;
  Uint8List? next = onePixel;
  final asked = <({double lat, double lon, int zoom})>[];

  @override
  Future<Uint8List?> load({required double lat, required double lon, required int zoom}) async {
    asked.add((lat: lat, lon: lon, zoom: zoom));
    return next;
  }
}

class FakeClips implements ClipFiles {
  final files = <String, PickedClip>{};
  PickedClip? next = const PickedClip(name: 'IMG_1.MOV', bytes: 4200000, path: '/tmp/1.mov');
  bool denied = false;
  final asked = <bool>[];
  final given = <String>[];

  @override
  bool hasCamera = true;

  @override
  Future<PickedClip?> pick({required bool camera}) async {
    asked.add(camera);
    if (denied) throw PhotoDenied(camera: camera);
    return next;
  }

  @override
  Future<void> save(String file, PickedClip clip) async => files[file] = clip;
  @override
  Future<Uri?> find(String file) async => files.containsKey(file) ? Uri.file('/$file') : null;
  @override
  Future<void> delete(String file) async => files.remove(file);
  @override
  Future<void> deleteAll() async => files.clear();
  @override
  Future<void> give(String file, {required String name, required Rect origin}) async =>
      given.add(name);
  @override
  Uri place(PickedClip clip) => Uri.file(clip.path);
  @override
  Future<void> drop(PickedClip clip) async => dropped.add(clip.path);

  final dropped = <String>[];

  /// The last file with videos that was given away, and the next one that is chosen.
  Uint8List? pack;

  @override
  Future<ClipBytes?> read(String file) async => switch (files[file]) {
    final clip? => ClipBytes(clip.bytes, (from, to) async* {
      yield Uint8List(to - from);
    }),
    null => null,
  };
  @override
  Future<void> saveBytes(String file, ClipBytes video) async {
    final bytes = await video.all(0, video.length);
    files[file] = PickedClip(name: file, bytes: bytes.length, path: '/$file');
  }

  @override
  Future<ClipBytes?> pickPack() async => switch (pack) {
    final pack? => ClipBytes(pack.length, (from, to) => Stream.value(pack.sublist(from, to))),
    null => null,
  };
  @override
  Future<void> givePack(
    Stream<List<int>> bytes, {
    required String name,
    required Rect origin,
  }) async {
    given.add(name);
    final all = BytesBuilder();
    await bytes.forEach(all.add);
    pack = all.takeBytes();
  }
}

/// Plays nothing: a test moves it with [seek]. [picture]: what it shows.
class FakePlayer extends ClipPlayer {
  FakePlayer({this.broken = false, this.picture});

  final bool broken;
  final Widget Function()? picture;
  double speed = 1;
  bool closed = false, muted = false;

  @override
  Future<void> mute() async => muted = true;

  @override
  Duration length = Duration.zero, position = Duration.zero;
  @override
  bool playing = false;
  @override
  double get aspect => 9 / 16;

  @override
  Future<void> open(Uri uri) async {
    if (broken) throw StateError('not a video');
    length = const Duration(seconds: 21);
  }

  @override
  Future<void> play() async => _now(() => playing = true);
  @override
  Future<void> pause() async => _now(() => playing = false);
  @override
  Future<void> seek(Duration to) async => _now(() => position = to);
  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;

  void _now(VoidCallback change) {
    if (closed) return;
    change();
    notifyListeners();
  }

  @override
  Widget view() => picture?.call() ?? const SizedBox.expand();

  @override
  void dispose() {
    closed = true;
    super.dispose();
  }
}

class FakePhone extends Phone {
  FakePhone._(this._players)
    : super(
        photos: FakePhotos(),
        location: FakeLocation(),
        background: FakeBackground(),
        files: FakeFiles(),
        maps: FakeMaps(),
        clips: FakeClips(),
        newPlayer: _players.next,
      );

  factory FakePhone() => FakePhone._(FakePlayers());

  final FakePlayers _players;
  FakePlayers get players => _players;

  @override
  FakeClips get clips => super.clips as FakeClips;

  @override
  FakePhotos get photos => super.photos as FakePhotos;
  @override
  FakeLocation get location => super.location as FakeLocation;
  @override
  FakeBackground get background => super.background as FakeBackground;
  @override
  FakeFiles get files => super.files as FakeFiles;
  @override
  FakeMaps get maps => super.maps as FakeMaps;
}

/// The players that were opened, the last one last.
class FakePlayers {
  final all = <FakePlayer>[];
  bool broken = false;
  Widget Function()? picture;

  FakePlayer next() {
    all.add(FakePlayer(broken: broken, picture: picture));
    return all.last;
  }
}
