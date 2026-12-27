/// What body, cardio and the videos of sets need from the device besides the core: photos, positions, files to
/// read and to give away. Each behind an interface, so that tests bring their own and a
/// browser can say what it cannot do.
library;

import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'clips.dart';
import 'map_pictures.dart';
import 'phone_native.dart' if (dart.library.js_interop) 'phone_web.dart' as impl;

/// The parts together. [openPhone] for the real ones.
class Phone {
  const Phone({
    required this.photos,
    required this.location,
    required this.background,
    required this.files,
    required this.clips,
    required this.newPlayer,
    this.maps = const NoMapPictures(),
  });

  final PhotoFiles photos;
  final LocationSource location;
  final BackgroundSupport background;
  final SharedFiles files;

  /// The videos of sets, and what plays one.
  final ClipFiles clips;
  final ClipPlayer Function() newPlayer;

  /// None until there is an account (the sync step brings it).
  final MapPictures maps;
}

Phone openPhone() => impl.openPhone();

// ---- Photos ----

/// The device does not let the app use the camera or the photos.
class PhotoDenied implements Exception {
  const PhotoDenied({required this.camera});
  final bool camera;
}

/// Progress photos: chosen or taken, made smaller, and kept as files of the app. They never
/// leave the device by themselves.
abstract interface class PhotoFiles {
  bool get hasCamera;

  /// A JPEG at most 1600 px wide. Null when the lifter closed the picker. Throws
  /// [PhotoDenied].
  Future<Uint8List?> pick({required bool camera});

  Future<void> save(String id, Uint8List bytes);

  /// Null when the file is gone.
  Future<Uint8List?> read(String id);
  Future<void> delete(String id);
  Future<void> deleteAll();
}

// ---- Positions ----

class LocationFix {
  const LocationFix({
    required this.lat,
    required this.lon,
    required this.at,
    required this.accuracy,
    this.altitude,
  });

  final double lat, lon;

  /// When it was measured, in milliseconds since 1970.
  final double at;

  /// Metres it may be off.
  final double accuracy;

  /// Metres above the sea; null when the receiver does not know it.
  final double? altitude;
}

/// Why there are no positions.
enum LocationProblem {
  /// This device has none.
  unsupported,

  /// Turned off for the whole device.
  off,

  /// Not allowed for this app; it can ask again.
  denied,

  /// Not allowed, and only the system settings can change that.
  deniedForever,
}

/// The words of the notice Android shows while an activity is recorded.
typedef RecordingNotice = ({String title, String text, String channel});

abstract interface class LocationSource {
  /// Recording goes on with the screen locked. In a browser it does not.
  bool get inBackground;

  /// Whether positions can be had. With [ask] the system may ask the lifter.
  Future<LocationProblem?> check({required bool ask});

  /// Positions, about one a second. [notice]: an activity is being recorded, so they go on
  /// in the background; without it they are only for looking whether there is a signal.
  Stream<LocationFix> positions({RecordingNotice? notice});

  /// The page of the system where location is allowed. False when there is none.
  Future<bool> openSettings();
}

/// What may stop a recording on Android while the phone is in a pocket.
class BackgroundStatus {
  const BackgroundStatus({
    required this.notifications,
    required this.batteryUnrestricted,
    required this.powerSaver,
  });

  final bool notifications, batteryUnrestricted, powerSaver;

  bool get allGood => notifications && batteryUnrestricted && !powerSaver;
}

abstract interface class BackgroundSupport {
  /// Null where the system has nothing to say about it (iOS, browsers).
  Future<BackgroundStatus?> status({bool askNotifications = false});
  Future<bool> openSettings();
}

// ---- Files ----

abstract interface class SharedFiles {
  /// Lets the lifter choose a file with one of these [extensions]. Null when closed.
  Future<({String name, Uint8List bytes})?> pick(List<String> extensions);

  /// Gives a file away: the share sheet on a phone, a download elsewhere. False when the
  /// lifter closed it. [origin]: where the sheet points at on an iPad.
  Future<bool> give({
    required String name,
    required String mime,
    required Uint8List bytes,
    required Rect origin,
  });
}
