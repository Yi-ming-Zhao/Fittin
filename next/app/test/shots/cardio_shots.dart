import 'dart:math';

import 'package:fittin/app/preview.dart';
import 'package:fittin/app/state.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/cardio/cardio_api.dart';
import 'package:fittin/features/cardio/cardio_strings.dart';
import 'package:fittin/features/cardio/recorder.dart';
import 'package:fittin/platform/phone.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

const _minute = 60000.0;

/// A run that began half an hour ago and goes on: positions on a crooked way, every 3 s.
Future<void> _running(Core core) async {
  const id = 'cardio-record:shot';
  final now = DateTime.now().millisecondsSinceEpoch.toDouble(), began = now - 27 * _minute;
  await core.startRecording(
    id: id,
    activity: 'cardio:running',
    at: began,
    ticks: began - now,
    autoPause: true,
  );
  var lat = 51.5073, lon = -0.1657, heading = 0.4;
  for (var at = began + 3000; at <= now; at += 3000) {
    final along = (at - began) / (27 * _minute);
    heading = 0.4 + 5.2 * along + 0.7 * sin(along * 17);
    lat += 9.1 * cos(heading) / 111195;
    lon += 9.1 * sin(heading) / 69200;
    await core.record(
      id: id,
      at: at,
      ticks: at - now,
      events: [RecordingEventFix(lat: lat, lon: lon, at: at, accuracy: 5)],
    );
  }
}

/// Rides and walks of the weeks before.
Future<void> _older(Core core) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  for (var i = 0; i < 24; i++) {
    final ride = i.isEven;
    await core.saveCardioRecord(
      'older-$i',
      CardioForm(
        activity: ride ? 'cardio:cycling' : 'cardio:incline-walking',
        at: now - (11 + i * 2.5) * 86400000,
        metrics: [
          MetricValue(metric: const CardioMetricDuration(), value: ride ? 2700.0 + i * 60 : 1800),
          ride
              ? MetricValue(metric: const CardioMetricDistance(), value: 18 + i * 0.4)
              : const MetricValue(metric: CardioMetricSpeed(), value: 5.5),
          if (!ride) const MetricValue(metric: CardioMetricIncline(), value: 12),
        ],
        note: '',
      ),
    );
  }
}

String _gpx() {
  final points = StringBuffer();
  for (var i = 0; i <= 200; i++) {
    final angle = i / 200 * 2 * pi;
    final time = DateTime.utc(2026, 12, 6, 7).add(Duration(seconds: i * 9)).toIso8601String();
    points.write(
      '<trkpt lat="${51.5073 + 0.0065 * sin(angle)}" lon="${-0.1657 + 0.011 * cos(angle * 1.0)}">'
      '<time>$time</time></trkpt>',
    );
  }
  return '<gpx><trk><type>running</type><trkseg>$points</trkseg></trk></gpx>';
}

const _csv =
    'Activity,Began,Minutes,Dist,HR\n'
    'Run,2026-12-02 06:40,31.5,6.1,148\n'
    'Bike,2026-12-05 18:10,55,22.4,131\n'
    'Run,2026-12-09 06:35,28,5.4,151\n';

/// Cardio: the hub, a record, recording in all its states, entering, importing, routes and
/// activities.
void main() {
  shots('cardio', (s) async {
    final app = s.app, w = CardioStrings(app.state.s);
    app.state.openBodyPage(BodyTabPage.cardio);
    await app.openTab('body');
    await s.picture('hub');
    await s.picture('hub-whole', tall: 1500);

    // A run with its route.
    final hub = (await s.tester.runAsync(app.core.cardio))!;
    final run = hub.recent.first;
    await app.tap(find.byKey(Key('cardio-${run.id}')));
    await s.picture('record');
    await s.picture('record-whole', tall: 1700);
    await app.tap(find.byKey(const Key('cardio-menu')));
    await s.picture('record-menu');
    await app.tapText(w.edit);
    await s.picture('editor');
    await s.leave();
    await s.leave();

    // More than the hub shows.
    await s.tester.runAsync(() => _older(app.core));
    app.state.bodyChanged();
    await app.settle();
    await app.tap(find.byKey(const Key('records-all')));
    await s.picture('records');
    await s.leave();
    await app.tap(find.byKey(const Key('cardio-routes')));
    await s.picture('routes');
    await s.leave();

    await app.tap(find.byKey(const Key('cardio-import')));
    await s.picture('import');
    app.phone.files.choose('morning-run.gpx', _gpx());
    await app.tapText(w.choose);
    await s.picture('import-gpx');
    app.phone.files.choose('log.csv', _csv);
    await app.tap(find.byKey(const Key('import-other')));
    await s.picture('import-csv', tall: 1100);
    await s.leave();

    await app.tapText(w.allActivities);
    await s.picture('activities');
    await app.tap(find.byKey(const Key('new-activity')));
    await s.picture('activity-editor', tall: 1300);
    await s.leave();
    await s.leave();

    // Recording, in all its states.
    app.phone.location.problem = LocationProblem.denied;
    app.phone.background.now = const BackgroundStatus(
      notifications: false,
      batteryUnrestricted: true,
      powerSaver: false,
    );
    await app.tap(find.byKey(const Key('start-cardio:running')));
    await s.picture('start');
    app.phone.background.now = null;
    await app.tap(find.byKey(const Key('use-location')));
    await s.picture('start-searching');
    app.phone.location.send(0);
    await s.picture('start-ready');
    await s.leave();

    await s.tester.runAsync(() => _running(app.core));
    app.state.bodyChanged();
    await app.settle();
    await s.picture('hub-recording');
    await app.tap(find.byKey(const Key('open-cardio-record:shot')));
    await s.picture('recording');
    await s.picture('recording-whole', tall: 1500);
    await app.tap(find.byKey(const Key('record-lock')));
    await s.picture('recording-locked');
    final hold = await s.tester.startGesture(
      s.tester.getCenter(find.byKey(const Key('record-unlock'))),
    );
    await s.tester.pump();
    await s.tester.pump(const Duration(seconds: 1));
    await hold.up();
    await app.settle();
    await app.tap(find.byKey(const Key('record-pause')));
    await s.picture('recording-paused');
    await app.tap(find.byKey(const Key('record-finish')));
    await s.picture('review', tall: 1700);
    CardioRecorder.of(app.state).release();
  });

  shots('cardio', demo: Demo.empty, (s) async {
    s.app.state.openBodyPage(BodyTabPage.cardio);
    await s.app.openTab('body');
    await s.picture('empty');
  });
}
