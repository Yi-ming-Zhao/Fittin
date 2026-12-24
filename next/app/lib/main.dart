import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/demo.dart';
import 'app/preview.dart';
import 'app/state.dart';
import 'bridge/channel.dart';
import 'bridge/core.dart';
import 'design/gallery.dart';
import 'platform/platform.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Puts what is on screen into the page, for screen readers and for the browser test.
    SemanticsBinding.instance.ensureSemantics();
  }
  _addFontLicenses();
  final preview = Preview.current;
  final folder = kIsWeb ? null : await appFolder();
  final demo = preview.demo;
  final device = await openDevice(folder, keep: demo == null);
  if (preview.screen == 'gallery') {
    // The components alone, without the core: for design review and screenshots.
    runApp(GalleryApp(device: device, preview: preview, deviceLanguage: deviceLanguage()));
    return;
  }
  final channel = openCoreChannel(
    databasePath: folder == null ? 'fittin.db' : '$folder/fittin.db',
    demo: demo != null,
  );
  final core = Core(
    demo != null && (preview.loading || preview.failing)
        ? LoadingChannel(channel, failing: preview.failing)
        : channel,
  );
  runApp(
    FittinApp(
      preview: preview,
      state: AppState(
        core: core,
        device: device,
        deviceLanguage: deviceLanguage(),
        forcedLanguage: preview.language,
        forcedPalette: preview.palette,
        prepare: demo == null ? null : () => fillDemo(demo, core, device),
      ),
    ),
  );
}

/// The licences of the bundled fonts, in the app's licence page.
void _addFontLicenses() {
  const fonts = {
    'Fraunces': 'OFL-Fraunces.txt',
    'Inter': 'OFL-Inter.txt',
    'Instrument Sans': 'OFL-InstrumentSans.txt',
    'Instrument Serif': 'OFL-InstrumentSerif.txt',
    'JetBrains Mono': 'OFL-JetBrainsMono.txt',
    'Noto Sans SC': 'OFL-NotoSansSC.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: name, value: file) in fonts.entries) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
}

/// Where the database and the prefs live on this device. Unused in a browser.
Future<String> appFolder() async {
  final folder = await getApplicationSupportDirectory();
  await folder.create(recursive: true);
  return folder.path;
}

/// Where the database file lives on this device. Unused in a browser.
Future<String> databasePath() async => kIsWeb ? 'fittin.db' : '${await appFolder()}/fittin.db';

/// `zh` when the device prefers Chinese, else `en`.
String deviceLanguage() {
  final locales = PlatformDispatcher.instance.locales;
  for (final locale in locales) {
    if (locale.languageCode == 'zh') return 'zh';
    if (locale.languageCode == 'en') return 'en';
  }
  return 'en';
}
