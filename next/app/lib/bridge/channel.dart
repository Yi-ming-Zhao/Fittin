/// Opens the real core for the platform the app runs on.
library;

import 'core.dart';
import 'channel_native.dart' if (dart.library.js_interop) 'channel_web.dart' as platform;

/// On phones and desktops [databasePath] is the database file. A browser has one
/// database per site and ignores it; there [demo] runs a core in memory instead.
CoreChannel openCoreChannel({required String databasePath, bool demo = false}) =>
    platform.openCoreChannel(databasePath: databasePath, demo: demo);
