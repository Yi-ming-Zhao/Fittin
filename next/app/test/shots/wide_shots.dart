// The main pages and the session on a tablet on its side, where they have two columns.
@TestOn('vm')
library;

import 'package:fittin/app/preview.dart';
import 'package:fittin/app/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shots.dart';

const _wide = ['wide-dark', 'wide-light'];

void main() {
  shots('wide', (s) async {
    final app = s.app;
    await s.picture('today');
    for (final tab in ['pr', 'body', 'me']) {
      await app.openTab(tab);
      await s.picture(tab);
    }
    app.state.openBodyPage(BodyTabPage.cardio);
    await app.openTab('body');
    await s.picture('cardio');
    await app.openTab('plans');
    await s.picture('plans');
  }, looks: _wide);

  shots(
    'wide',
    (s) async {
      await s.app.tap(find.byKey(const Key('continue-workout')));
      await s.picture('session');
    },
    demo: Demo.open,
    looks: _wide,
  );
}
