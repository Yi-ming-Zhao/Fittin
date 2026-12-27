// The body page on the real core: weighing in, the log, body fat and waist, and progress
// photos.
@TestOn('vm')
library;

import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/body/body_api.dart';
import 'package:fittin/features/body/body_strings.dart';
import 'package:fittin/features/body/photo_compare.dart';
import 'package:fittin/features/body/photos.dart';
import 'package:fittin/widgets/number_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_phone.dart';
import 'helpers.dart';

extension on Harness {
  BodyStrings get w => BodyStrings(state.s);

  Future<BodyView> body() async => (await tester.runAsync(core.body))!;

  /// Weigh-ins of the last days through the core: the days ago and the kilograms.
  Future<void> weighed(Map<int, double> days) => tester.runAsync(() async {
    final now = DateTime.now();
    for (final MapEntry(key: ago, value: weight) in days.entries) {
      await core.saveMeasurement(
        'day-$ago',
        MeasurementForm(
          at: DateTime(now.year, now.month, now.day - ago, 0, 1).millisecondsSinceEpoch.toDouble(),
          weight: kg(weight),
          bodyFat: ago == 0 ? 17.2 : null,
          waist: ago == 0 ? const Length(value: 84.5, unit: LengthUnitCm()) : null,
          note: ago == 0 ? 'Fasted' : '',
        ),
      );
    }
  });

  Future<void> keys(String text) async {
    for (final key in text.split('')) {
      await tester.tap(
        find.descendant(of: find.byType(BottomSheet), matching: find.text(key)).last,
      );
      await tester.pump();
    }
  }
}

/// The text of a number as [BigNum] draws it.
Finder number(String text) =>
    find.byWidgetPredicate((widget) => widget is BigNum && widget.value == text);

void main() {
  setUpAll(loadFonts);

  test('a time is typed from the right, a number as usual', () {
    FormNumber field(FormKind kind, [double? value]) =>
        FormNumber(id: 1, label: '', kind: kind, value: value);
    final time = field(FormKind.time);
    expect((time.shown, time.value), ('—', null));
    for (final (i, key) in '4512'.split('').indexed) {
      time.type(key, fresh: i == 0);
    }
    expect((time.shown, time.value), ('45:12', 2712));
    time.type('0', fresh: false);
    expect((time.shown, time.value), ('4:51:20', 17480));
    time.type('del', fresh: false);
    expect(time.shown, '45:12');
    time.type('7', fresh: true);
    expect((time.shown, time.value), ('0:07', 7));
    expect(field(FormKind.time, 3725).shown, '1:02:05');
    expect(field(FormKind.number, 80.5).shown, '80.5');
    expect(field(FormKind.whole, 152.4).shown, '152');
    final whole = field(FormKind.whole)
      ..type('1', fresh: true)
      ..type('.', fresh: false)
      ..type('5', fresh: false);
    expect(whole.shown, '15');
  });

  testWidgets('the first weigh-in is one number', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('body');
    expect(find.text(app.w.firstTitle), findsOneWidget);
    await app.tapText(app.w.weighIn);
    await app.keys('81.4');
    await app.tapText(app.w.save);
    expect(find.byKey(const Key('weight')), findsOneWidget);
    expect((await app.body()).weight.latest, 81.4);
    // One value has no line and no average.
    expect(find.text(app.w.oneMore), findsOneWidget);
    expect(find.byType(TrendChart), findsNothing);
  });

  testWidgets('a normal morning is two taps', (tester) async {
    final app = await Harness.start(tester);
    await app.weighed({1: 81.4, 2: 81.9});
    await app.openTab('body');
    await app.tap(find.byKey(const Key('weigh-in')));
    await app.tap(find.text('81.2'));
    final weight = (await app.body()).weight;
    expect((weight.latest, weight.change, weight.days), (81.2, -0.2, 3));
    expect(number('81.2'), findsWidgets);
    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text(app.w.savedWeight('81.2 kg')), findsOneWidget);
  });

  testWidgets('a weight nobody has is refused in the sheet', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('body');
    await app.tapText(app.w.weighIn);
    await app.keys('8');
    await app.tapText(app.w.save);
    expect(find.text(app.w.problem(const MeasurementProblemWeight(), kg: true)), findsOneWidget);
    expect((await app.body()).log, isEmpty);
  });

  testWidgets('a measurement is corrected, deleted, and the delete undone', (tester) async {
    final app = await Harness.start(tester);
    await app.weighed({0: 81.4, 1: 81.9});
    await app.openTab('body');
    await app.tap(find.byKey(const Key('measurement-day-0')));
    await app.tap(find.byKey(const Key('field-waist')));
    await app.keys('84');
    await app.tap(find.byKey(const Key('measurement-save')));
    var log = (await app.body()).log;
    expect((log.first.waist, log.first.weight, log.first.note), (84, 81.4, 'Fasted'));

    await app.tap(find.byKey(const Key('measurement-day-0')));
    await app.tap(find.byKey(const Key('measurement-delete')));
    log = (await app.body()).log;
    expect(log.map((one) => one.id), ['day-1']);
    expect(find.byKey(const Key('measurement-day-0')), findsNothing);
    await tester.tap(find.text(app.t('undo')));
    await app.settle();
    expect((await app.body()).log.length, 2);
    await app.show(find.byKey(const Key('measurement-day-0')));
    expect(find.byKey(const Key('measurement-day-0')), findsOneWidget);
  });

  testWidgets('kg and lb change the body page and not the gym', (tester) async {
    final app = await Harness.start(tester);
    await app.weighed({0: 81.4, 1: 81.9});
    await app.openTab('body');
    await tester.tap(
      find.descendant(of: find.byKey(const Key('body-unit')), matching: find.text('lb')),
    );
    await app.settle();
    expect(number('179.5'), findsWidgets);
    final body = await app.body();
    expect((body.unit, body.waist.latest), (const WeightUnitLbs(), 33.3));
    expect(app.state.unit, const WeightUnitKg());
  });

  testWidgets('the chart follows the range, and body fat has its own', (tester) async {
    final app = await Harness.start(tester);
    await app.weighed({0: 81.4, 1: 81.9, 60: 84, 200: 86});
    await app.openTab('body');
    int points() => tester.widget<TrendChart>(find.byType(TrendChart).last).points.length;
    expect(points(), 3, reason: '90 days');
    await app.tap(find.byKey(const Key('range-30')));
    expect(points(), 2);
    await app.tap(find.byKey(const Key('range-all')));
    expect(points(), 4);
    expect(app.device.prefs['bodyRange'], 0);
    await app.tap(find.byKey(const Key('body-fat')));
    expect(points(), 1);
    await app.tapText(app.w.measure);
    expect(find.text(app.w.newTitle), findsOneWidget);
  });

  testWidgets('photos are taken, compared, chosen and deleted', (tester) async {
    final app = await Harness.start(tester);
    await app.weighed({0: 81.4, 1: 81.9});
    await app.openTab('body');
    await app.tapText(app.w.addPhoto);
    // The sheet is as high as its lines.
    expect(tester.getSize(find.byType(SheetFrame)).height, lessThan(300));
    await app.tap(find.byKey(const Key('photo-camera')));
    expect(app.phone.photos.asked, [true]);
    expect(app.phone.photos.files.length, 1);
    var photos = (await tester.runAsync(app.core.photos))!;
    expect((photos.single.width, photos.single.weight), (1, 81.4));
    expect(find.text(app.w.photosOne), findsOneWidget);

    // An old one from the gallery, through the state: the day is asked for in a dialog.
    final before = DateTime.now().subtract(const Duration(days: 70));
    await tester.runAsync(() => keepPhoto(app.state, onePixel, before));
    app.state.bodyChanged();
    await app.settle();
    await app.show(find.byType(PhotoCompare));
    expect(find.byType(PhotoCompare), findsOneWidget);
    expect(find.text(app.w.apart(70)), findsOneWidget);
    final compare = find.byKey(const Key('photo-compare'));
    await tester.drag(compare, const Offset(-80, 0));
    await tester.pump();

    await app.tap(find.byKey(const Key('photos-all')));
    expect(find.text(app.w.onlyHere), findsOneWidget);
    photos = (await tester.runAsync(app.core.photos))!;
    await app.tap(find.byKey(Key('photo-${photos.last.id}')));
    await app.tap(find.byKey(const Key('photo-delete')));
    await app.tapText(app.w.delete);
    expect(app.phone.photos.files.keys, [photos.first.id]);
    expect((await tester.runAsync(app.core.photos))!.length, 1);
  });

  testWidgets('without the right to the camera it says so', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('body');
    app.phone.photos.denied = true;
    await app.tapText(app.w.addPhoto);
    await app.tap(find.byKey(const Key('photo-camera')));
    expect(find.text(app.w.cameraDenied), findsOneWidget);
    app.phone.photos
      ..denied = false
      ..hasCamera = false
      ..next = null;
    await app.tapText(app.w.addPhoto);
    expect(app.phone.photos.files, isEmpty);
  });

  testWidgets('cards keep the width of a phone on a tablet', (tester) async {
    final app = await Harness.start(tester, size: const Size(1024, 1366));
    await app.openTab('body');
    await app.weighed({for (var day = 0; day < 9; day++) day: 81.4});
    app.state.bodyChanged();
    await app.settle();
    final card = tester.getRect(find.byKey(const Key('weight-card')));
    // In the left one of two columns, which are in the middle together.
    expect(card.width, Space.column);
    expect(card.left, (1024 - TwoColumns.widest) / 2);
  });

  for (final language in ['en', 'zh']) {
    for (final MapEntry(key: phone, value: size) in phones.entries) {
      testWidgets('the body fits, also with large text: $language, $phone', (tester) async {
        final app = await Harness.start(tester, language: language, size: size);
        tester.platformDispatcher.textScaleFactorTestValue = size.width < 360 ? 1.3 : 1;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await app.openTab('body');
        final targets = meetsGuideline(androidTapTargetGuideline);
        await expectLater(tester, targets);
        await app.weighed({for (var day = 0; day < 40; day++) day: 81.4 + day % 5 * 0.35});
        await tester.runAsync(() async {
          await keepPhoto(app.state, onePixel, DateTime.now());
          await keepPhoto(app.state, onePixel, DateTime.now().subtract(const Duration(days: 40)));
        });
        app.state.bodyChanged();
        await app.settle();
        await expectLater(tester, targets);
        await app.show(find.text(app.w.logTitle));
        await app.tap(find.byKey(const Key('weigh-in')));
        await expectLater(tester, targets);
        await app.tap(find.byKey(const Key('weigh-in-more')));
        await expectLater(tester, targets);
        await tester.tapAt(const Offset(20, 10));
        await app.settle();
        await app.tap(find.byKey(const Key('waist')));
        await tester.tapAt(const Offset(20, 10));
        await app.settle();
        await app.show(find.byType(PhotoCompare));
        await app.tap(find.byKey(const Key('photos-all')));
        expect(find.text(app.w.onlyHere), findsOneWidget);
        await expectLater(tester, targets);
        await app.state.navigator.currentState!.maybePop();
        await app.settle();
        await app.show(find.text(app.w.logTitle));
        await app.tap(find.byKey(const Key('log-all')));
        await app.settle();
        await expectLater(tester, targets);
        expect(app.state.bodyPage, BodyTabPage.body);
      });
    }
  }
}
