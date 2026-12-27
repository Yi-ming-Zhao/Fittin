/// The rendered parts of the bar, the plates and the dumbbells (tool/models), decoded once and
/// kept, so that nothing flickers when a set changes.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'equipment_parts.dart';

class EquipmentImages extends ChangeNotifier {
  EquipmentImages._();

  static final instance = EquipmentImages._();

  final _images = <String, ui.Image>{};
  final _loading = <String, Future<void>>{};

  /// The picture of a part, or null while it is being read.
  ui.Image? operator [](String name) => _images[name];

  /// Everything a bar with plates of [unit] needs in one view, or in both.
  static List<String> bar(String unit, {bool stage = true, bool front = true}) => [
    if (stage)
      for (final name in EquipmentParts.stage.keys)
        if (_wanted(name, unit)) 'stage_$name',
    if (front)
      for (final name in EquipmentParts.front.keys)
        if (_wanted(name, unit)) 'front_$name',
  ];

  static bool _wanted(String name, String unit) {
    final other = unit == 'kg' ? 'lb' : 'kg';
    return !name.startsWith(other) && name != 'blank_$other';
  }

  static final List<String> dumbbells = List.unmodifiable([
    for (var i = 0; i < EquipmentParts.bells.length; i++) 'bell_$i',
  ]);

  /// Reads everything in the background, a few at a time so that no frame is dropped: about
  /// 600 kB of files, 23 MB in memory.
  Future<void> warm() async {
    final names = [...bar('kg'), ...dumbbells, ...bar('lb')];
    for (var i = 0; i < names.length; i += 4) {
      await load(names.skip(i).take(4));
    }
  }

  /// Reads the parts that are not here yet; listeners hear once, when all of them are.
  Future<void> load(Iterable<String> names) async {
    final missing = [
      for (final name in names)
        if (!_images.containsKey(name)) name,
    ];
    if (missing.isEmpty) return;
    await Future.wait([for (final name in missing) _loading[name] ??= _read(name)]);
    notifyListeners();
  }

  Future<void> _read(String name) async {
    try {
      final buffer = await rootBundle.loadBuffer('assets/equipment/$name.webp');
      final codec = await ui.instantiateImageCodecFromBuffer(buffer);
      _images[name] = (await codec.getNextFrame()).image;
      codec.dispose();
    } catch (error, stack) {
      // The caption still says what to load; the drawing stays away.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'equipment images'),
      );
    } finally {
      unawaited(_loading.remove(name));
    }
  }
}
