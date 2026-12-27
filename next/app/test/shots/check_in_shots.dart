import 'package:fittin/features/body/check_in_strings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// The private check-in. What is entered here is made up.
void main() => shots('check_in', (s) async {
  final (tester, app) = (s.tester, s.app);
  final w = CheckInStrings(app.state.s);
  Future<void> tap(String key) => app.tap(find.byKey(Key(key)));

  await app.openTab('body');
  await app.show(find.byKey(const Key('check-in')));
  await s.picture('row');
  await tap('check-in');
  await s.picture('empty');
  await tap('sleep-quality-4');
  await tap('energy-3');
  await tap('recovery-4');
  await tap('discomfort-2');
  await tap('part-BodyPartKnee');
  await tap('trigger');
  await tester.enterText(find.byKey(const Key('words')), s.app.state.s.zh ? '深蹲到底' : 'Deep squats');
  await tester.pump();
  await tap('words-save');
  await tap('check-in-sleep');
  for (final key in ['7', '.', '5']) {
    await tester.tap(find.text(key).last);
    await tester.pump();
  }
  await s.picture('number');
  await tap('reading-save');
  await tap('private-PrivateKindSupplements');
  await s.picture('adult');
  await app.tapText(w.adultYes);
  await tester.enterText(
    find.byKey(const Key('words')),
    s.app.state.s.zh ? '每天 5 克' : 'Creatine, 5 g',
  );
  await tester.pump();
  await s.picture('words');
  await tap('words-save');
  await s.picture('whole', tall: 1900);
});
