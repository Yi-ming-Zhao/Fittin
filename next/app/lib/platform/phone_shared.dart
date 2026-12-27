/// The parts that go through the same plugins on a phone and in a browser.
library;

import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import 'clips.dart';
import 'phone.dart';
import 'phone_native.dart' if (dart.library.js_interop) 'phone_web.dart' as impl;

/// Size and quality of 1.6.
mixin PluginPhotos {
  Future<Uint8List?> pick({required bool camera}) async {
    try {
      final file = await ImagePicker().pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 88,
        // The place where a picture was taken is nobody's business.
        requestFullMetadata: false,
      );
      return await file?.readAsBytes();
    } on PlatformException catch (error) {
      if (error.code.endsWith('_access_denied') || error.code.endsWith('_access_restricted')) {
        throw PhotoDenied(camera: camera);
      }
      rethrow;
    }
  }
}

mixin PluginClips {
  Future<PickedClip?> pick({required bool camera}) async {
    try {
      final file = await ImagePicker().pickVideo(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxDuration: camera ? const Duration(minutes: 5) : null,
      );
      if (file == null) return null;
      return PickedClip(name: file.name, bytes: await file.length(), path: file.path);
    } on PlatformException catch (error) {
      if (error.code.endsWith('_access_denied') || error.code.endsWith('_access_restricted')) {
        throw PhotoDenied(camera: camera);
      }
      rethrow;
    }
  }

  Future<ClipBytes?> pickPack() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        // No type of its own on iOS: any file, and its first bytes say what it is.
        XTypeGroup(extensions: ['fittinclip'], uniformTypeIdentifiers: ['public.data']),
      ],
    );
    if (file == null) return null;
    return ClipBytes(await file.length(), (from, to) => inPieces(from, to, file.openRead));
  }
}

/// A browser reads all that it is asked for at once: it is asked for 4 MB at a time.
Stream<List<int>> inPieces(
  int from,
  int to,
  Stream<List<int>> Function(int from, int to) read,
) async* {
  const piece = 4 * 1024 * 1024;
  for (var at = from; at < to; at += piece) {
    yield* read(at, at + piece < to ? at + piece : to);
  }
}

class PluginLocation implements LocationSource {
  @override
  bool get inBackground => impl.locationInBackground;

  @override
  Future<LocationProblem?> check({required bool ask}) async {
    if (!impl.locationSupported) return LocationProblem.unsupported;
    if (!await Geolocator.isLocationServiceEnabled()) return LocationProblem.off;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && ask) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.denied || LocationPermission.unableToDetermine => LocationProblem.denied,
      LocationPermission.deniedForever => LocationProblem.deniedForever,
      LocationPermission.whileInUse || LocationPermission.always => null,
    };
  }

  @override
  Stream<LocationFix> positions({RecordingNotice? notice}) =>
      Geolocator.getPositionStream(locationSettings: impl.recordingSettings(notice)).map(
        (position) => LocationFix(
          lat: position.latitude,
          lon: position.longitude,
          at: position.timestamp.millisecondsSinceEpoch.toDouble(),
          accuracy: position.accuracy,
          // Without an accuracy the altitude is only a 0 in its place.
          altitude: position.altitudeAccuracy > 0 ? position.altitude : null,
        ),
      );

  @override
  Future<bool> openSettings() => Geolocator.openAppSettings();
}

class PluginFiles implements SharedFiles {
  @override
  Future<({String name, Uint8List bytes})?> pick(List<String> extensions) async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: extensions.map((e) => e.toUpperCase()).join(', '),
          extensions: extensions,
          // FIT and TCX have no type of their own on iOS: any file, and the core looks at it.
          uniformTypeIdentifiers: const ['public.data'],
        ),
      ],
    );
    return file == null ? null : (name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<bool> give({
    required String name,
    required String mime,
    required Uint8List bytes,
    required Rect origin,
  }) async {
    if (!impl.hasShareSheet) return impl.saveFile(name, mime, bytes);
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mime, name: name)],
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }
}
