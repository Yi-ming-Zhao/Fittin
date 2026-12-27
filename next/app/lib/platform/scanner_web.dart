import 'package:flutter/widgets.dart';

import 'scanner.dart';

Widget scannerView({
  required ValueChanged<String> onText,
  required Widget Function(BuildContext context, ScanTrouble trouble) trouble,
}) => Builder(builder: (context) => trouble(context, ScanTrouble.failed));
