import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/state.dart';
import 'bridge/channel.dart';
import 'bridge/core.dart';
import 'platform/platform.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Puts what is on screen into the page, for screen readers and for the browser test.
    SemanticsBinding.instance.ensureSemantics();
  }
  final folder = kIsWeb ? null : await appFolder();
  final device = await openDevice(folder);
  final core = Core(
    openCoreChannel(databasePath: folder == null ? 'fittin.db' : '$folder/fittin.db'),
  );
  runApp(
    FittinApp(
      state: AppState(core: core, device: device, deviceLanguage: deviceLanguage()),
    ),
  );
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
