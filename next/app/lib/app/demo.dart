/// Fills the core of a `?demo=` preview through the core's own demo request.
library;

import '../bridge/core.dart';
import '../platform/platform.dart';
import 'preview.dart';

/// The workout the core's demo leaves open.
const _open = 'demo-today';

Future<void> fillDemo(Demo demo, Core core, Device device) async {
  if (demo == Demo.empty) return;
  final now = DateTime.now();
  final ms = now.millisecondsSinceEpoch;
  await core.ask(RequestDemo(now: ms.toDouble(), offsetMinutes: now.timeZoneOffset.inMinutes));
  if (demo == Demo.next) {
    await core.ask(
      const RequestCommand(workout: _open, id: 'demo-put-away', changes: [ChangeDiscard()]),
    );
    return;
  }
  // The core's last set is a minute old, so its rest is still running.
  device.prefs['rest'] = {'workout': _open, 'end': ms + 120000, 'seconds': 180};
}
