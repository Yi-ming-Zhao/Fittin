import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// Every tab as it opens.
void main() => shots('tabs', (s) async {
  await s.picture('today');
  for (final tab in ['plans', 'ai', 'pr', 'body', 'me']) {
    if (find.byKey(Key('tab-$tab')).evaluate().isEmpty) continue;
    await s.app.openTab(tab);
    await s.picture(tab);
  }
});
