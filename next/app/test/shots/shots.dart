// Pictures of screens straight from a widget test, on the real core with the made-up lifter:
// no web build, no browser. A file of pictures is `test/shots/<area>_shots.dart` (not `_test`,
// so CI does not run it):
//
//     tool/shots.sh test/shots/today_shots.dart        → ~/.cache/fittin-shots/today/*.png
//
//     void main() => shots('today', (s) async {
//       await s.picture('today');
//       await s.app.openTab('plans');
//       await s.picture('plans');
//     });
//
// Every step runs once for each of [looks]; the pictures are named `<look>-<name>.png`.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fittin/app/account.dart';
import 'package:fittin/app/preview.dart';
import 'package:fittin/design/components/equipment_images.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Language, palette, size and text scale of a set of pictures.
typedef Look = ({String language, String palette, ui.Size size, double text});

const Map<String, Look> allLooks = {
  'en-dark': (language: 'en', palette: 'obsidianBrass', size: ui.Size(390, 844), text: 1),
  'zh-light': (language: 'zh', palette: 'porcelainInk', size: ui.Size(390, 844), text: 1),
  'zh-dark': (language: 'zh', palette: 'obsidianBrass', size: ui.Size(390, 844), text: 1),
  'en-light': (language: 'en', palette: 'porcelainInk', size: ui.Size(390, 844), text: 1),
  // A tablet on its side: two columns.
  'wide-dark': (language: 'en', palette: 'obsidianBrass', size: ui.Size(1024, 768), text: 1),
  'wide-light': (language: 'zh', palette: 'porcelainInk', size: ui.Size(1024, 768), text: 1),
  // The smallest phone with larger text.
  'en-small': (language: 'en', palette: 'obsidianBrass', size: ui.Size(320, 640), text: 1.3),
  'zh-small': (language: 'zh', palette: 'porcelainInk', size: ui.Size(320, 640), text: 1.3),
};

class Shooter {
  Shooter(this.tester, this.app, this.look, this.folder);

  final WidgetTester tester;
  final Harness app;
  final String look;
  final Directory folder;

  /// Leaves the page that is open.
  Future<void> leave() async {
    await app.state.navigator.currentState!.maybePop();
    await app.settle();
  }

  /// Taps beside the sheet that is open.
  Future<void> closeSheet() async {
    await tester.tapAt(const Offset(20, 10));
    await app.settle();
  }

  /// Saves what is on screen now, at twice the size. [tall]: on a screen that is this high,
  /// so that a whole page is on one picture.
  Future<void> picture(String name, {double? tall}) async {
    final size = tester.view.physicalSize;
    if (tall != null) tester.view.physicalSize = ui.Size(size.width, tall);
    await app.settle();
    // Images are read in real time, not in that of the test.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async {
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final area = Offset.zero & tester.view.physicalSize;
      final image = await layer.toImage(area, pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${folder.path}/$look-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });
    debugPrint('shot $look-$name');
    if (tall != null) {
      tester.view.physicalSize = size;
      await app.settle();
    }
  }
}

/// Runs [steps] for each of the [looks] named, or for those in the environment (`LOOKS=en-dark`).
/// [demo]: nine weeks of training, with the workout of today open (`Demo.open`), without it
/// (`Demo.next`), or a new lifter (`Demo.empty`). [link]: the server of the account.
void shots(
  String area,
  Future<void> Function(Shooter s) steps, {
  Demo demo = Demo.next,
  List<String> looks = const ['en-dark', 'zh-light'],
  AccountLink Function()? link,
}) {
  final env = Platform.environment;
  final wanted = env['LOOKS']?.split(',') ?? looks;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
    // The icons, which the other tests do not need.
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final look in wanted) {
    testWidgets('$area $look${demo == Demo.next ? '' : ' ${demo.name}'}', (tester) async {
      final how = allLooks[look]!;
      final folder = Directory('${env['FITTIN_SHOTS'] ?? '.shots'}/$area')
        ..createSync(recursive: true);
      debugDisableShadows = false;
      tester.platformDispatcher.textScaleFactorTestValue = how.text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(EquipmentImages.instance.warm);
      try {
        final app = await Harness.start(
          tester,
          language: how.language,
          size: how.size,
          demo: demo,
          palette: how.palette,
          link: link?.call(),
        );
        await steps(Shooter(tester, app, look, folder));
      } finally {
        debugDisableShadows = true;
      }
    });
  }
}
