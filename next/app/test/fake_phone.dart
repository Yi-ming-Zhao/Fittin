// The parts of a phone that body and cardio use, in the hands of a test.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:fittin/platform/map_pictures.dart';
import 'package:fittin/platform/phone.dart';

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

class FakePhone extends Phone {
  FakePhone()
    : super(
        photos: FakePhotos(),
        location: FakeLocation(),
        background: FakeBackground(),
        files: FakeFiles(),
        maps: FakeMaps(),
      );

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
