/// Starting a plan. Until the new flow is built this opens the setup screen of the alpha.
library;

import 'package:material_ui/material_ui.dart';

import '../../bridge/core.dart';
import '../../screens/setup_screen.dart';

Future<void> startPlan(BuildContext context, ProgramView program) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => SetupScreen(program: program.program.id)));
