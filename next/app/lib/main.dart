import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'bridge/channel.dart';
import 'bridge/core.dart';
import 'features/bridge_demo/demo_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Puts what is on screen into the page, for screen readers and for the browser test.
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(FittinApp(core: Core(openCoreChannel(databasePath: await databasePath()))));
}

/// Where the database file lives on this device. Unused in a browser.
Future<String> databasePath() async {
  if (kIsWeb) return 'fittin.db';
  final folder = await getApplicationSupportDirectory();
  await folder.create(recursive: true);
  return '${folder.path}/fittin.db';
}

class FittinApp extends StatelessWidget {
  const FittinApp({super.key, required this.core});

  final Core core;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fittin',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2E5E4E), useMaterial3: true),
      home: DemoScreen(core: core),
    );
  }
}
