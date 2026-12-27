// One cardio route to the account and back, on the real core and a server in memory: only
// after a tap, with a way to stop, and never half of one.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:fittin/app/account.dart';
import 'package:fittin/app/account_strings.dart';
import 'package:fittin/app/demo_server.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/cardio/cardio_api.dart';
import 'package:fittin/features/cardio/cardio_record_screen.dart';
import 'package:fittin/features/cardio/route_drawing.dart';
import 'package:fittin/features/me/cloud_routes_screen.dart';
import 'package:fittin/features/me/me_widgets.dart' show openPage;
import 'package:fittin/platform/secrets.dart';
import 'package:fittin/platform/transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _email = 'lifter@example.com', _password = 'made-up-password';

/// Twenty minutes, a position a second: three parts.
final _run = () {
  final start = DateTime.utc(2026, 12, 1, 6);
  final points = [
    for (var i = 0; i < 1200; i++)
      '<trkpt lat="${(51.5 + i * 2e-5).toStringAsFixed(5)}" lon="-0.16">'
          '<time>${start.add(Duration(seconds: i)).toIso8601String()}</time></trkpt>',
  ];
  return '<gpx><trk><type>running</type><trkseg>${points.join()}</trkseg></trk></gpx>';
}();

/// The way to the server, which can be cut.
class _Line implements Transport {
  _Line(this.server);
  final DemoServer server;

  /// So many more parts go through, up or down; then nobody answers.
  int? partsLeft;

  /// Parts wait for this.
  Completer<void>? hold;

  /// So many parts are refused, as after sixty in a minute.
  int tooOften = 0;

  /// Instead of the next part from the server.
  String? wrongPart;

  @override
  Future<ServerAnswer> send(
    String method,
    Uri url,
    Map<String, String> headers, [
    String? body,
  ]) async {
    if (url.path.contains('/chunks/')) {
      if (hold case final hold?) await hold.future;
      if (tooOften > 0) {
        tooOften--;
        return const ServerAnswer(429, '{"code":"rate_limited"}');
      }
      if (partsLeft case final left?) {
        if (left == 0) server.offline = true;
        partsLeft = left - 1;
      }
      if (wrongPart case final part? when method == 'GET') return ServerAnswer(200, part);
    }
    return server.send(method, url, headers, body);
  }
}

class _Phone {
  _Phone(this.app, this.line);
  final Harness app;
  final _Line line;

  static Future<_Phone> start(
    WidgetTester tester,
    DemoServer server, {
    bool signedIn = true,
    String language = 'en',
    Size size = const Size(390, 844),
  }) async {
    if (server.accounts.isEmpty) server.add(_email, _password);
    final line = _Line(server);
    final app = await Harness.start(
      tester,
      language: language,
      size: size,
      link: AccountLink(
        transport: line,
        secrets: MemorySecrets(safe: true),
        address: 'https://fittin.example.com',
      ),
    );
    final phone = _Phone(app, line);
    if (signedIn) {
      await tester.runAsync(() => app.state.account.signIn(_email, _password, create: false));
      await phone.settle();
    }
    return phone;
  }

  WidgetTester get tester => app.tester;
  AccountController get account => app.state.account;
  DemoAccount get mine => line.server.accounts[_email]!;
  String ac(String key) => app.state.s.ac(key);

  /// What was said about routes, without the names of the parts.
  List<String> get asked => [
    for (final ask in line.server.asked)
      if (ask.contains('private-routes'))
        ask.split(' ').first + (ask.contains('/chunks/') ? ' part' : ' route'),
  ];

  Future<void> settle() async {
    for (var i = 0; i < 100; i++) {
      await app.settle();
      if (!account.syncing) return;
    }
    fail('it never ends');
  }

  Future<void> tap(String key) async {
    await app.show(find.byKey(Key(key)));
    await app.tap(find.byKey(Key(key)));
    await settle();
  }

  /// The record of the run, imported from a file.
  Future<String> import() async {
    final core = app.core;
    return (await tester.runAsync(() async {
      final answer = await core.importFile('file', 'run.gpx', utf8.encode(_run));
      final id = (answer as ResponseImport).value.activities.single.record.id;
      await core.importRecords('file', [id]);
      return id;
    }))!;
  }

  Future<void> open(Widget page) async {
    unawaited(openPage<void>(app.state.navigator.currentContext!, page));
    await app.settle(frames: const Duration(milliseconds: 800));
    await settle();
  }

  Future<void> openRecord(String id) => open(CardioRecordScreen(id: id));
  Future<void> openList() => open(const CloudRoutesScreen());

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await app.settle(frames: const Duration(milliseconds: 800));
  }

  Future<CardioRecordView> record(String id) async =>
      (await tester.runAsync(() => app.core.cardioRecord(id)))!;

  /// The route is brought from the account.
  Future<void> bring(String cloud) async {
    await tap('route-$cloud');
    await tap('route-bring');
    await app.settle(frames: const Duration(milliseconds: 800));
  }
}

void main() {
  testWidgets('it goes up after a tap, and can be removed', (tester) async {
    final phone = await _Phone.start(tester, DemoServer());
    final id = await phone.import();
    await tester.runAsync(phone.account.sync);
    expect(phone.asked, isEmpty);

    await phone.openRecord(id);
    expect(find.byKey(const Key('route-keep')), findsOneWidget, reason: screenText());
    expect(phone.asked, ['GET route'], reason: 'looking sends no route');
    expect(phone.mine.routes, isEmpty);

    await phone.tap('route-keep');
    expect(find.byKey(const Key('route-there')), findsOneWidget, reason: screenText());
    expect(phone.asked.sublist(1), ['GET route', 'PUT part', 'PUT part', 'PUT part', 'PUT route']);
    final there = phone.mine.routes.single;
    expect((there['incomplete'], there['activityName']), (false, 'Running'));

    // It is known the next time too.
    await phone.back();
    await phone.openRecord(id);
    expect(find.byKey(const Key('route-there')), findsOneWidget);

    await phone.tap('route-remove');
    await phone.app.tapText(phone.app.state.s.t('cancel'));
    expect(phone.mine.routes, hasLength(1));
    await phone.tap('route-remove');
    await phone.app.tap(
      find.descendant(of: find.byType(FittinDialog), matching: find.text(phone.ac('routeRemove'))),
    );
    await phone.settle();
    expect(phone.mine.routes, isEmpty, reason: screenText());
    expect(find.byType(RouteDrawing), findsOneWidget, reason: 'here it stays');

    // After a deleted one it can go again.
    await phone.tap('route-keep');
    expect(phone.mine.routes.single['version'], 3);
    phone.account.close();
  });

  testWidgets('it comes to its record, or becomes one, on another device', (tester) async {
    final server = DemoServer();
    final first = await _Phone.start(tester, server);
    final id = await first.import();
    await tester.runAsync(first.account.sync);
    await first.openRecord(id);
    await first.tap('route-keep');
    final cloud = first.mine.routes.single['id']! as String;
    first.account.close();

    // Its record came with the sync, without the route.
    final second = await _Phone.start(tester, server);
    expect((await second.record(id)).route, isFalse);
    await second.openList();
    await second.bring(cloud);
    expect(find.text(second.ac('cloudAdded')), findsOneWidget, reason: screenText());
    expect((await second.record(id)).route, isTrue);
    expect(find.textContaining(second.ac('cloudHere')), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await second.settle();
    await second.tap('route-$cloud');
    expect(find.text(second.ac('cloudHereBody')), findsOneWidget);
    expect(find.byKey(const Key('route-bring')), findsNothing);
    await second.tap('route-open');
    await second.app.settle(frames: const Duration(milliseconds: 800));
    expect(find.byType(RouteDrawing), findsOneWidget, reason: screenText());
    expect(find.byKey(const Key('route-there')), findsOneWidget);
    second.account.close();

    // Here there is no record of it.
    second.mine.events.clear();
    final third = await _Phone.start(tester, server);
    await third.openList();
    await third.bring(cloud);
    expect(find.text(third.ac('cloudMade')), findsOneWidget, reason: screenText());
    final made = await third.record(cloud);
    expect((made.route, made.card.name, made.card.seconds), (true, 'Running', 1199.0));
    third.account.close();
  });

  testWidgets('a connection that breaks half way leaves one clear sentence', (tester) async {
    final phone = await _Phone.start(tester, DemoServer());
    final id = await phone.import();
    await phone.openRecord(id);
    phone.line.partsLeft = 1;
    await phone.tap('route-keep');
    expect(find.text(phone.ac('routeNotSent')), findsOneWidget, reason: screenText());
    expect(find.textContaining(phone.ac('routeHalf')), findsOneWidget);
    expect(phone.mine.routes.single['incomplete'], isTrue);
    phone.line
      ..partsLeft = null
      ..server.offline = false;
    await phone.tap('route-again');
    expect(find.byKey(const Key('route-there')), findsOneWidget, reason: screenText());
    expect(phone.mine.routes.single['incomplete'], isFalse);

    // Without a connection it is not said where the route is.
    await phone.back();
    phone.line.server.offline = true;
    await phone.openRecord(id);
    expect(find.text(phone.ac('routeUnknown')), findsOneWidget, reason: screenText());
    phone.line.server.offline = false;
    await phone.tap('route-again');
    expect(find.byKey(const Key('route-there')), findsOneWidget);
    phone.account.close();
  });

  testWidgets('half of one can be deleted in the list', (tester) async {
    final phone = await _Phone.start(tester, DemoServer());
    final id = await phone.import();
    await phone.openRecord(id);
    phone.line.partsLeft = 2;
    await phone.tap('route-keep');
    phone.line
      ..partsLeft = null
      ..server.offline = false;
    await phone.back();
    await phone.openList();
    final cloud = phone.mine.routes.single['id']! as String;
    await phone.tap('route-$cloud');
    expect(find.text(phone.ac('cloudBrokenBody')), findsOneWidget, reason: screenText());
    await phone.tap('route-delete');
    expect(phone.mine.routes, isEmpty);
    expect(phone.mine.routeParts[cloud] ?? const {}, isEmpty);
    phone.account.close();
  });

  testWidgets('stopped, it is taken back', (tester) async {
    final phone = await _Phone.start(tester, DemoServer());
    final id = await phone.import();
    await phone.openRecord(id);
    phone.line.hold = Completer();
    await phone.tap('route-keep');
    expect(find.text(phone.ac('routeSending')), findsOneWidget, reason: screenText());
    await phone.tap('route-stop');
    expect(find.text(phone.ac('routeStopping')), findsOneWidget);
    phone.line.hold!.complete();
    phone.line.hold = null;
    await phone.settle();
    expect(find.byKey(const Key('route-keep')), findsOneWidget, reason: screenText());
    expect(phone.mine.routes, isEmpty);
    expect(phone.asked.last, 'DELETE route');
    phone.account.close();
  });

  testWidgets('a server that wants a break gets one', (tester) async {
    final phone = await _Phone.start(tester, DemoServer());
    final id = await phone.import();
    await phone.openRecord(id);
    phone.line.tooOften = 1;
    await phone.tap('route-keep');
    expect(find.byKey(const Key('route-stop')), findsOneWidget, reason: screenText());
    for (var i = 0; i < 62; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await phone.settle();
    expect(find.byKey(const Key('route-there')), findsOneWidget, reason: screenText());

    // Stopped while it waits.
    await tester.runAsync(() => phone.account.oneRoute.remove(id));
    phone.line.tooOften = 1;
    await phone.settle();
    await phone.tap('route-keep');
    await phone.tap('route-stop');
    await tester.pump(const Duration(seconds: 2));
    await phone.settle();
    expect(find.byKey(const Key('route-keep')), findsOneWidget, reason: screenText());
    expect(phone.mine.routes, isEmpty);
    phone.account.close();
  });

  testWidgets('signed out there is nothing about it', (tester) async {
    final phone = await _Phone.start(tester, DemoServer(), signedIn: false);
    final id = await phone.import();
    await phone.openRecord(id);
    expect(find.byType(RouteDrawing), findsOneWidget);
    expect(find.byKey(const Key('route-keep')), findsNothing);
    expect(find.text(phone.ac('routeLooking')), findsNothing);
    expect(phone.line.server.asked, isEmpty);

    // And after signing out while the page is open.
    await tester.runAsync(() => phone.account.signIn(_email, _password, create: false));
    await phone.settle();
    expect(find.byKey(const Key('route-keep')), findsOneWidget, reason: screenText());
    await tester.runAsync(phone.account.signOut);
    await phone.settle();
    expect(find.byKey(const Key('route-keep')), findsNothing);
    phone.account.close();
  });

  testWidgets('a damaged answer changes nothing', (tester) async {
    final server = DemoServer();
    final first = await _Phone.start(tester, server);
    final id = await first.import();
    await first.openRecord(id);
    await first.tap('route-keep');
    final cloud = first.mine.routes.single['id']! as String;
    first.account.close();
    first.mine.events.clear();

    final second = await _Phone.start(tester, server);
    await second.openList();
    final good = second.mine.routeManifests[cloud]!;
    for (final (trouble, damage) in <(String, void Function())>[
      ('errRouteDamaged', () => second.line.wrongPart = '{"points":[]}'),
      ('errRouteDamaged', () => second.line.wrongPart = '<html>'),
      (
        'errRouteDamaged',
        () => second.mine.routeManifests[cloud] = {
          ...good,
          'chunks': ['../../manifest'],
        },
      ),
      (
        'errRouteChanged',
        () => second.mine.routeManifests[cloud] = {'version': 2, 'deleted': true},
      ),
      ('errServer', () => server.broken = const ServerAnswer(200, '<html>')),
      ('errOffline', () => second.line.partsLeft = 1),
    ]) {
      damage();
      await second.bring(cloud);
      expect(find.textContaining(second.ac(trouble)), findsOneWidget, reason: screenText());
      second.line
        ..wrongPart = null
        ..partsLeft = null;
      server
        ..broken = null
        ..offline = false;
      second.mine.routeManifests[cloud] = good;
      await second.back();
    }
    final hub = (await tester.runAsync(second.app.core.cardio))!;
    expect(hub.records, 0);

    // The button is there to try again, and then it works.
    second.line.partsLeft = 1;
    await second.bring(cloud);
    second.line.partsLeft = null;
    server.offline = false;
    await second.tap('route-bring');
    await second.app.settle(frames: const Duration(milliseconds: 800));
    expect(find.text(second.ac('cloudMade')), findsOneWidget, reason: screenText());
    second.account.close();
  });

  for (final language in ['en', 'zh']) {
    testWidgets('every state fits 320 px at 1.3 times the text: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final server = DemoServer();
      final phone = await _Phone.start(
        tester,
        server,
        language: language,
        size: const Size(320, 640),
      );
      final id = await phone.import();
      Future<void> look(String key, String where) async {
        await phone.app.show(find.byKey(Key(key)));
        expectTargets(tester, where);
      }

      server.offline = true;
      await phone.openRecord(id);
      await look('route-again', 'not known');
      server.offline = false;
      await phone.tap('route-again');
      await look('route-keep', 'not there');
      phone.line.hold = Completer();
      await phone.tap('route-keep');
      await look('route-stop', 'going up');
      phone.line
        ..partsLeft = 1
        ..hold!.complete()
        ..hold = null;
      await phone.settle();
      await look('route-again', 'half');
      phone.line.partsLeft = null;
      server.offline = false;
      await phone.tap('route-again');
      await look('route-remove', 'there');
      server.offline = true;
      await phone.tap('route-remove');
      expectTargets(tester, 'the question');
      await phone.app.tap(
        find.descendant(
          of: find.byType(FittinDialog),
          matching: find.text(phone.ac('routeRemove')),
        ),
      );
      await phone.settle();
      expect(find.textContaining(phone.ac('routeNotRemoved')), findsOneWidget);
      await look('route-remove', 'not removed');
      server.offline = false;
      final cloud = phone.mine.routes.single['id']! as String;
      await phone.back();
      await phone.openList();
      await phone.tap('route-$cloud');
      expectTargets(tester, 'here');
      await phone.back();
      await tester.runAsync(() => phone.app.core.deleteRoute(id));
      await phone.back();
      await phone.openList();
      await phone.tap('route-$cloud');
      expectTargets(tester, 'to bring');
      phone.line.hold = Completer();
      await phone.tap('route-bring');
      expectTargets(tester, 'coming');
      phone.line
        ..partsLeft = 0
        ..hold!.complete()
        ..hold = null;
      await phone.settle();
      expectTargets(tester, 'did not come');
      phone.account.close();
    });
  }
}
