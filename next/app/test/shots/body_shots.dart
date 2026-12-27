import 'dart:io';

import 'package:fittin/app/preview.dart';
import 'package:fittin/features/body/body_api.dart';
import 'package:fittin/features/body/body_strings.dart';
import 'package:fittin/features/body/photo_compare.dart';
import 'package:fittin/features/body/photos.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// The body page and everything it opens. The two photos are drawings, made for this.
void main() {
  shots('body', (s) async {
    final app = s.app, w = BodyStrings(app.state.s);
    await app.openTab('body');
    await s.picture('page');
    await s.picture('page-whole', tall: 1900);

    await app.tap(find.byKey(const Key('weigh-in')));
    await s.picture('weigh-in');
    await app.tap(find.byKey(const Key('weigh-in-more')));
    await s.picture('measurement');
    await s.closeSheet();
    await app.tap(find.byKey(const Key('waist')));
    await s.picture('waist');
    await s.closeSheet();

    await s.tester.runAsync(() async {
      for (final (name, ago) in [('before', 63), ('after', 1)]) {
        final bytes = await File('test/shots/photos/$name.jpg').readAsBytes();
        await keepPhoto(app.state, bytes, DateTime.now().subtract(Duration(days: ago)));
      }
    });
    app.state.bodyChanged();
    await app.settle();
    await app.show(find.byType(PhotoCompare));
    await s.tester.ensureVisible(find.byType(PhotoCompare));
    await s.picture('photos');
    // The first is that of the photos, the second that of the log.
    await app.tap(find.text(w.all).first);
    await s.picture('photos-all');
    final photos = (await s.tester.runAsync(app.core.photos))!;
    await app.tap(find.byKey(Key('photo-${photos.last.id}')));
    await s.picture('photo');
    await s.leave();
    await s.leave();
    await app.show(find.text(w.logTitle));
    await app.tap(find.text(w.all).last);
    await s.picture('log');
  });

  shots('body', demo: Demo.empty, (s) async {
    await s.app.openTab('body');
    await s.picture('empty', tall: 1000);
  });
}
