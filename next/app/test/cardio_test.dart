// Cardio on the real core: the first page, recording with positions and with the clock, the
// lock, entering by hand, importing, routes, and activities of one's own.
@TestOn('vm')
library;

import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/cardio/cardio_api.dart';
import 'package:fittin/features/cardio/cardio_format.dart';
import 'package:fittin/features/cardio/cardio_strings.dart';
import 'package:fittin/features/cardio/laps_list.dart';
import 'package:fittin/features/cardio/recorder.dart';
import 'package:fittin/features/cardio/route_drawing.dart';
import 'package:fittin/platform/phone.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _run = '''<gpx><trk><type>running</type><trkseg>
<trkpt lat="51.50" lon="-0.16"><time>2026-12-01T06:00:00Z</time></trkpt>
<trkpt lat="51.51" lon="-0.16"><time>2026-12-01T06:06:00Z</time></trkpt>
<trkpt lat="51.51" lon="-0.14"><time>2026-12-01T06:14:00Z</time></trkpt>
</trkseg></trk></gpx>''';

extension on Harness {
  CardioStrings get w => CardioStrings(state.s);
  CardioRecorder get recorder => CardioRecorder.of(state);

  Future<CardioHub> hub() async => (await tester.runAsync(core.cardio))!;

  /// The Body tab on its cardio page.
  Future<void> openCardio() async {
    state.openBodyPage(BodyTabPage.cardio);
    await openTab('body');
  }

  Future<void> entered(String id, String activity, Map<CardioMetric, double> metrics) =>
      tester.runAsync(
        () => core.saveCardioRecord(
          id,
          CardioForm(
            activity: activity,
            at: DateTime.now().millisecondsSinceEpoch - 3600000.0,
            metrics: [
              for (final MapEntry(key: metric, :value) in metrics.entries)
                MetricValue(metric: metric, value: value),
            ],
            note: '',
          ),
        ),
      );

  Future<void> import() async {
    phone.files.choose('run.gpx', _run);
    await tap(find.byKey(const Key('cardio-import')));
    await tapText(w.choose);
    expect(margins(), 1);
    await tap(find.byKey(const Key('import-save')));
  }

  /// The buttons at the bottom keep the margins of the page. How many there are.
  int margins() {
    const buttons = [
      ...['use-location', 'record-start', 'by-hand', 'record-lap', 'record-pause', 'record-lock'],
      ...['record-finish', 'record-resume', 'record-unlock', 'cardio-save', 'import-save'],
      ...['activity-save', 'cardio-editor-save'],
    ];
    final screen = tester.view.physicalSize, side = Space.side(screen.width);
    var count = 0;
    for (final button in buttons) {
      for (final at in find.byKey(Key(button)).evaluate()) {
        final box = tester.getRect(find.byElementPredicate((element) => element == at));
        expect(box.left, greaterThanOrEqualTo(side - 0.1), reason: button);
        expect(box.right, lessThanOrEqualTo(screen.width - side + 0.1), reason: button);
        expect(box.bottom, lessThanOrEqualTo(screen.height - Space.x3 + 0.1), reason: button);
        count++;
      }
    }
    return count;
  }

  /// Positions so many metres apart, half a second or so of real time between them.
  Future<void> move(Iterable<double> metres) async {
    for (final at in metres) {
      phone.location.send(at);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle();
  }

  Future<void> keys(String text) async {
    for (final key in text.split('')) {
      await tester.tap(find.descendant(of: find.byType(NumberKeys), matching: find.text(key)));
      await tester.pump();
    }
  }
}

void main() {
  setUpAll(loadFonts);

  test('each sport says how fast in its own way', () {
    String? text(Tempo tempo) => tempoText(tempo, pace: 325.4, speed: 24.26);
    expect(text(const TempoPerKm()), '5:25/km');
    expect(text(const TempoPer500m()), '5:25/500 m');
    expect(text(const TempoKmPerHour()), '24.3 km/h');
    expect(tempoText(const TempoPerKm(), pace: null, speed: 5), isNull);
    expect((kmText(5.294), kmText(123.44)), ('5.29 km', '123.4 km'));
    expect(limitText(const CardioMetricHeartRate(), 260), '260 bpm');
  });

  testWidgets('a run is recorded, looked at and saved', (tester) async {
    final app = await Harness.start(tester);
    final location = app.phone.location..problem = LocationProblem.denied;
    await app.openTab('today');
    await app.tapText(app.state.s.zh ? '记录有氧' : 'Record cardio');
    expect(find.text(app.w.thisWeek), findsNothing, reason: 'nothing done, nothing shown');
    await app.tap(find.byKey(const Key('start-cardio:running')));
    // Nothing is asked before the lifter says so.
    expect(find.text(app.w.allowTitle), findsOneWidget);
    expect(location.notices, isEmpty);
    await app.tap(find.byKey(const Key('use-location')));
    expect(find.text(app.w.searching), findsOneWidget);
    PrimaryButton start() => tester.widget(find.byKey(const Key('record-start')));
    expect(start().onPressed, isNull);
    location.send(0, accuracy: 80);
    await app.settle();
    expect(start().onPressed, isNull, reason: 'too rough');
    location.send(0);
    await app.settle();
    expect(find.text(app.w.ready(5)), findsOneWidget);
    expect(location.notices, [null], reason: 'only looking');

    await app.tap(find.byKey(const Key('record-start')));
    expect(location.notices.last!.title, app.w.noticeTitle);
    await app.move([0, 5, 10, 15]);
    expect(find.byType(RouteDrawing), findsOneWidget);
    expect(find.text(app.w.phase(const RecordingPhaseRecording())), findsOneWidget);
    final km = app.recorder.view!.card.km!;
    expect(km, greaterThan(0.009));

    await app.tap(find.byKey(const Key('record-lap')));
    await app.tap(find.byKey(const Key('record-pause')));
    expect(location.listening, isFalse, reason: 'a pause saves the battery');
    expect(find.text(app.w.phase(const RecordingPhasePaused())), findsOneWidget);
    await app.tap(find.byKey(const Key('record-resume')));
    expect(location.listening, isTrue);
    await app.move([100, 105]);
    await app.tap(find.byKey(const Key('record-pause')));
    await app.tap(find.byKey(const Key('record-finish')));

    expect(find.byKey(const Key('cardio-save')), findsOneWidget);
    expect(find.byType(LapsList), findsOneWidget);
    await app.tap(find.byKey(const Key('cardio-save')));
    final hub = await app.hub();
    expect((hub.open.length, hub.records), (0, 1));
    expect(hub.recent.single.source, const CardioSourceDevice());
    expect(app.recorder.view, isNull);
    // The page shows it.
    expect(find.byKey(Key('cardio-${hub.recent.single.id}')), findsOneWidget);
    expect(find.text(app.w.thisWeek), findsOneWidget);
  });

  testWidgets('a clock goes on while another page is open, and one goes on at a time', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:rowing')));
    expect(find.text(app.w.clockTitle), findsOneWidget);
    await app.tap(find.byKey(const Key('record-start')));
    expect(app.phone.location.notices, isEmpty);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await app.state.navigator.currentState!.maybePop();
    await app.settle();
    final id = app.recorder.view!.card.id;
    expect(find.byKey(Key('open-$id')), findsOneWidget);
    // Another activity leads back to the one that is open.
    await app.tap(find.byKey(const Key('start-cardio:running')));
    expect(find.byKey(const Key('record-pause')), findsOneWidget);
    expect(app.recorder.view!.card.seconds, greaterThanOrEqualTo(1));

    await app.tap(find.byKey(const Key('record-more')));
    expect(find.text(app.w.autoPause), findsNothing, reason: 'it has no route');
    await app.tapText(app.w.discard);
    await app.tapText(app.w.discard);
    expect((await app.hub()).open, isEmpty);
    expect(app.recorder.view, isNull);
  });

  testWidgets('a locked screen opens only when its button is held', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:rowing')));
    await app.tap(find.byKey(const Key('record-start')));
    await app.tap(find.byKey(const Key('record-lock')));
    expect(find.byKey(const Key('record-pause')), findsNothing);
    // Neither a tap, nor back, nor anything else on the screen.
    await tester.tap(find.byKey(const Key('record-unlock')));
    await app.settle();
    await tester.longPress(find.byKey(const Key('moving-time')), warnIfMissed: false);
    await app.state.navigator.currentState!.maybePop();
    await app.settle();
    expect(find.byKey(const Key('record-unlock')), findsOneWidget);
    expect(app.recorder.isRecording, isTrue);
    final hold = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('record-unlock'))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await hold.up();
    await app.settle();
    expect(find.byKey(const Key('record-pause')), findsOneWidget);
    app.recorder.release();
  });

  testWidgets('lost positions interrupt a run and are said', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:running')));
    final location = app.phone.location..send(0);
    await app.settle();
    await app.tap(find.byKey(const Key('record-start')));
    await app.move([0, 5]);
    location.fail();
    await app.settle();
    expect(find.text(app.w.phase(const RecordingPhaseInterrupted())), findsOneWidget);
    expect(find.text(app.w.interruptedBody), findsOneWidget);
    location.problemAfterAsking = LocationProblem.off;
    await app.tap(find.byKey(const Key('record-resume')));
    expect(find.text(app.w.locationProblem('off')), findsOneWidget);
    location.problemAfterAsking = null;
    await app.tap(find.byKey(const Key('record-resume')));
    expect(find.text(app.w.phase(const RecordingPhaseRecording())), findsOneWidget);
    app.recorder.release();
  });

  testWidgets('what Android may do to a recording is said, and leads to its settings', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    app.phone.background.now = const BackgroundStatus(
      notifications: true,
      batteryUnrestricted: true,
      powerSaver: true,
    );
    app.phone.location
      ..problem = LocationProblem.denied
      ..problemAfterAsking = LocationProblem.deniedForever;
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:running')));
    expect(find.text(app.w.backgroundSaver), findsOneWidget);
    await app.tap(find.byKey(const Key('background')));
    expect(app.phone.background.settingsOpened, 1);
    await app.tap(find.byKey(const Key('auto-pause')));
    expect(app.device.prefs['autoPause'], true);
    await app.tap(find.byKey(const Key('use-location')));
    expect(find.text(app.w.locationProblem('deniedForever')), findsOneWidget);
    await app.tap(find.byKey(const Key('use-location')));
    expect(app.phone.location.settingsOpened, 1);
    // In a browser it says that the page must stay open.
    expect(find.text(app.w.webNote), findsNothing);
  });

  testWidgets('a browser says that it records only while it is open', (tester) async {
    final app = await Harness.start(tester);
    app.phone.location.inBackground = false;
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:running')));
    expect(find.text(app.w.webNote), findsOneWidget);
  });

  testWidgets('a record is typed in: what is missing comes first', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:running')));
    await app.tap(find.byKey(const Key('by-hand')));
    final save = find.byKey(const Key('cardio-editor-save'));
    await app.keys('2810');
    await tester.tap(save);
    await app.settle();
    await app.keys('5.29');
    await tester.tap(save);
    await app.settle();
    final card = (await app.hub()).recent.single;
    expect((card.seconds, card.km, card.source), (1690, 5.29, const CardioSourceManual()));

    // Corrected from its page; what is out of range is said at its row.
    await app.tap(find.byKey(Key('cardio-${card.id}')));
    expect(find.text(tempoText(card.tempo, pace: card.pace, speed: null)!), findsNothing);
    await app.tap(find.byKey(const Key('cardio-menu')));
    await app.tapText(app.w.edit);
    await app.tapText(app.w.metric(const CardioMetricHeartRate()));
    await app.keys('9');
    await tester.tap(save);
    await app.settle();
    expect(find.text(app.w.range('30 bpm', '260 bpm')), findsOneWidget);
    await app.keys('150');
    await tester.tap(save);
    await app.settle();
    final record = (await tester.runAsync(() => app.core.cardioRecord(card.id)))!;
    expect(record.metrics.last.value, 150);
    expect(find.text(app.w.metric(const CardioMetricHeartRate())), findsOneWidget);

    await app.tap(find.byKey(const Key('cardio-menu')));
    await app.tapText(app.w.deleteRecord);
    expect((await app.hub()).records, 0);
    await tester.tap(find.text(app.t('undo')));
    await app.settle();
    expect((await app.hub()).records, 1);
  });

  testWidgets('a recording without a distance asks for it before it is saved', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.tap(find.byKey(const Key('start-cardio:running')));
    app.phone.location.send(0);
    await app.settle();
    await app.tap(find.byKey(const Key('record-start')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await app.settle();
    await app.tap(find.byKey(const Key('record-pause')));
    await app.tap(find.byKey(const Key('record-finish')));
    await app.tap(find.byKey(const Key('cardio-save')));
    expect(find.byKey(const Key('cardio-editor-save')), findsOneWidget, reason: screenText());
    await app.keys('0.01');
    await tester.tap(find.byKey(const Key('cardio-editor-save')));
    await app.settle();
    final hub = await app.hub();
    expect((hub.records, hub.recent.single.km), (1, 0.01));
  });

  testWidgets('a file is looked at, imported once, and its route given away', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.import();
    expect(find.text(app.w.imported(1)), findsOneWidget);
    final card = (await app.hub()).recent.single;
    expect(card.source, const CardioSourceGpx());

    // The same file again: nothing to take.
    await app.tap(find.byKey(const Key('cardio-import')));
    await app.tapText(app.w.choose);
    expect(find.text(app.w.state(const ImportStateImported())), findsOneWidget);
    expect(tester.widget<PrimaryButton>(find.byKey(const Key('import-save'))).onPressed, isNull);
    await app.state.navigator.currentState!.maybePop();
    await app.settle();

    await app.tap(find.byKey(Key('cardio-${card.id}')));
    expect(find.byType(RouteDrawing), findsOneWidget);
    await app.tap(find.byKey(const Key('cardio-menu')));
    await app.tapText(app.w.exportGpx);
    await app.tapText(app.w.export);
    final file = app.phone.files.given.single;
    expect((file.name, file.mime), ('fittin-running-202612010600.gpx', 'application/gpx+xml'));
    expect(file.text, contains('<trkpt lat="51.5000000" lon="-0.1600000">'));

    // The map: not without an account, not without a yes, and then one point.
    await app.tap(find.byKey(const Key('show-map')));
    expect(find.text(app.w.mapSignIn), findsOneWidget);
    app.phone.maps.available = true;
    await app.tap(find.byKey(const Key('show-map')));
    expect(app.phone.maps.asked, isEmpty);
    await app.tapText(app.w.mapLoad);
    expect(app.phone.maps.asked.single.lat, closeTo(51.505, 1e-9));
    expect(find.byType(RouteDrawing), findsNothing);
    // A picture that does not come leaves the one that is there.
    app.phone.maps.next = null;
    await app.tap(find.byTooltip(app.w.zoomIn));
    expect(find.text(app.w.mapFailed), findsOneWidget);
    expect(find.byTooltip(app.w.mapClose), findsOneWidget);
    await app.tap(find.byTooltip(app.w.mapClose));
    expect(find.byType(RouteDrawing), findsOneWidget);

    await app.tap(find.byKey(const Key('cardio-menu')));
    await app.tapText(app.w.deleteRoute);
    await app.tapText(app.w.delete);
    expect(find.byType(RouteDrawing), findsNothing);
    expect((await app.hub()).recent.single.km, card.km);
  });

  testWidgets('a table without known headings asks for its columns', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    app.phone.files.choose('log.csv', 'When,How long\n2026-12-01 07:00,45\n');
    await app.tap(find.byKey(const Key('cardio-import')));
    await app.tapText(app.w.choose);
    expect(find.text(app.w.noColumns), findsOneWidget);
    await app.tap(find.byKey(const Key('field-ImportFieldStart')));
    await app.tap(find.byKey(const Key('column-0')));
    await app.tap(find.byKey(const Key('field-ImportFieldDuration')));
    await app.tap(find.byKey(const Key('column-1')));
    expect(find.text(app.w.found(1)), findsOneWidget);
    expect(find.text('45:00'), findsOneWidget);
    await app.tap(find.byKey(const Key('import-save')));
    expect((await app.hub()).recent.single.seconds, 2700);

    app.phone.files.choose('log.pdf', '%PDF');
    await app.tap(find.byKey(const Key('cardio-import')));
    await app.tapText(app.w.choose);
    expect(find.text(app.w.importProblem(const ImportProblemUnknown())), findsOneWidget);
  });

  testWidgets('an activity of one\'s own is made, used and deleted', (tester) async {
    final app = await Harness.start(tester);
    await app.openCardio();
    await app.tapText(app.w.allActivities);
    await app.tap(find.byKey(const Key('new-activity')));
    await app.tap(find.byKey(const Key('activity-save')));
    expect(find.text(app.w.activityProblem(const CardioActivityProblemNoName())), findsOneWidget);
    await tester.enterText(find.byKey(const Key('name-en')), 'Rucking');
    await app.tap(find.byKey(const Key('icon-CardioIconIncline')));
    // Asked twice: required.
    await app.tap(find.byKey(const Key('asks-CardioMetricDistance')));
    await app.tap(find.byKey(const Key('asks-CardioMetricDistance')));
    await app.tap(find.byKey(const Key('asks-CardioMetricCalories')));
    await app.tap(find.byKey(const Key('activity-save')));
    final all = (await tester.runAsync(app.core.cardioActivities))!;
    final own = all.first;
    expect((own.name, own.own, own.gps), ('Rucking', true, false));
    expect(own.fields.map((field) => field.required), [true, true, false]);
    expect(find.text(app.w.yours), findsOneWidget);

    await app.tap(find.byKey(Key('options-${own.id}')));
    expect(find.text(app.w.needs(['time', 'distance'])), findsOneWidget);
    await app.tapText(app.w.delete);
    expect((await tester.runAsync(app.core.cardioActivities))!.length, all.length - 1);
    await tester.tap(find.text(app.t('undo')));
    await app.settle();
    expect(find.text('Rucking'), findsOneWidget);

    // A copy of a built-in one keeps what it asks for.
    await app.tap(find.byKey(const Key('options-cardio:running')));
    await app.tapText(app.w.copy);
    expect(find.text('Running'), findsWidgets);
    await app.tap(find.byKey(const Key('activity-save')));
    expect((await tester.runAsync(app.core.cardioActivities))!.first.gps, isTrue);
  });

  for (final language in ['en', 'zh']) {
    for (final MapEntry(key: phone, value: size) in phones.entries) {
      testWidgets('cardio fits, also with large text: $language, $phone', (tester) async {
        final app = await Harness.start(tester, language: language, size: size);
        tester.platformDispatcher.textScaleFactorTestValue = size.width < 360 ? 1.3 : 1;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        // [buttons]: so many at the bottom.
        Future<void> check([int buttons = 0]) async {
          await expectLater(
            tester,
            meetsGuideline(androidTapTargetGuideline),
            reason: screenText(),
          );
          expect(app.margins(), buttons);
        }

        Future<void> back() async {
          await app.state.navigator.currentState!.maybePop();
          await app.settle();
        }

        await app.openCardio();
        await check();
        await app.import();
        await app.entered('ride', 'cardio:indoor-cycling', {
          const CardioMetricDuration(): 1920,
          const CardioMetricDistance(): 14.2,
          const CardioMetricHeartRate(): 131,
        });
        for (var i = 0; i < 6; i++) {
          await app.entered('walk$i', 'cardio:incline-walking', {
            const CardioMetricDuration(): 5400,
            const CardioMetricSpeed(): 5.5,
            const CardioMetricIncline(): 12,
          });
        }
        app.state.bodyChanged();
        await app.settle();
        await check();

        // The record with a route, and the others.
        await app.tap(find.byKey(const Key('records-all')));
        await check();
        await app.tapText(app.state.s.zh ? '跑步' : 'Running');
        await check();
        await app.tap(find.byKey(const Key('cardio-menu')));
        await check();
        await app.tapText(app.w.edit);
        await check(1);
        await back();
        await back();
        await back();
        await app.tap(find.byKey(const Key('cardio-routes')));
        await check();
        await back();
        await app.tapText(app.w.allActivities);
        await check();
        await app.tap(find.byKey(const Key('new-activity')));
        await check(1);
        await back();
        await back();

        // Recording, in all its states.
        app.phone.location.problem = LocationProblem.denied;
        app.phone.background.now = const BackgroundStatus(
          notifications: false,
          batteryUnrestricted: true,
          powerSaver: false,
        );
        await app.tap(find.byKey(const Key('start-cardio:running')));
        await check(2);
        await app.tap(find.byKey(const Key('use-location')));
        app.phone.location.send(0);
        await app.settle();
        await check(2);
        await app.tap(find.byKey(const Key('record-start')));
        await app.move([0, 5, 10]);
        await app.tap(find.byKey(const Key('record-lap')));
        await app.move([15]);
        await check(3);
        await app.tap(find.byKey(const Key('record-lock')));
        await check(1);
        final hold = await tester.startGesture(
          tester.getCenter(find.byKey(const Key('record-unlock'))),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await hold.up();
        await app.settle();
        await app.tap(find.byKey(const Key('record-pause')));
        await check(2);
        await app.tap(find.byKey(const Key('record-finish')));
        await check(1);
        await app.tap(find.byKey(const Key('cardio-save')));
        // The saved record has no button at its bottom.
        await check();
      });
    }
  }
}
