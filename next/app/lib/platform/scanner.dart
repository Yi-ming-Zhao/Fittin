/// The camera that reads QR codes, on a phone. A browser has none here: codes are pasted.
library;

import 'package:flutter/widgets.dart';

import 'platform.dart';
import 'scanner_native.dart' if (dart.library.js_interop) 'scanner_web.dart' as impl;

/// Why there is no picture.
enum ScanTrouble {
  /// The lifter did not allow the camera.
  denied,

  /// No camera, or it is in use.
  failed,
}

bool canScan(Device device) => device.system == 'android' || device.system == 'ios';

/// The picture of the camera. [onText] is called with what each code says, again and again
/// while it is in view.
Widget scannerView({
  required ValueChanged<String> onText,
  required Widget Function(BuildContext context, ScanTrouble trouble) trouble,
}) => impl.scannerView(onText: onText, trouble: trouble);
