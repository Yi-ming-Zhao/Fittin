import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:fittin/app/demo_account.dart';
import 'package:fittin/app/preview.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/cardio/cardio_api.dart';
import 'package:fittin/features/cardio/cardio_record_screen.dart';
import 'package:fittin/features/me/cloud_routes_screen.dart';
import 'package:fittin/platform/transport.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// The account in every state it can be in, and what lies behind it.
void main() {
  for (final show in [null, ...AccountPreview.values]) {
    late DemoLink link;
    shots('account', link: () => link = DemoLink(show), (s) async {
      final account = s.app.state.account;
      final server = link.server;
      await s.tester.runAsync(() => link.fill(s.app.core, s.app.device, s.app.state.language));
      if (show != AccountPreview.syncing) await s.tester.runAsync(account.sync);

      Future<void> tap(String key) async {
        await s.app.show(find.byKey(Key(key)));
        await s.app.tap(find.byKey(Key(key)));
        await s.app.settle(frames: const Duration(milliseconds: 800));
      }

      Future<void> type(String key, String text) async {
        final field = find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(EditableText),
        );
        await s.tester.enterText(field, text);
        await s.tester.pump();
      }

      await s.app.openTab('me');
      await tap('me-account');
      final name = show?.word ?? 'none';
      if (show == AccountPreview.syncing) {
        account.sync().ignore();
        await s.tester.pump(const Duration(milliseconds: 300));
      }
      await s.picture(name, tall: show == AccountPreview.signedIn ? 1100 : null);

      switch (show) {
        case null:
          await tap('own-server');
          await s.picture('own-server');
        case AccountPreview.out:
          await s.app.tapText(s.app.state.s.zh ? '注册账号' : 'Create account');
          await type('email-field', 'lifter@example.com');
          await type('password-field', 'short');
          await tap('sign-in');
          await s.picture('create');
        case AccountPreview.signedIn:
          await _aRoute(s, link);
          await tap('cloud-routes');
          await s.picture('routes');
          server.broken = const ServerAnswer(500, '');
          await tap('route-cardio-record:1');
          await s.picture('route-delete');
          await s.tester.binding.handlePopRoute();
          await s.app.settle();
          await s.tester.binding.handlePopRoute();
          await s.app.settle(frames: const Duration(milliseconds: 800));
          await tap('cloud-routes');
          await s.picture('routes-error');
          server.broken = null;
          await s.tester.binding.handlePopRoute();
          await s.app.settle(frames: const Duration(milliseconds: 800));
          await tap('device-demo-tablet');
          await s.picture('device');
          await s.tester.binding.handlePopRoute();
          await s.app.settle(frames: const Duration(milliseconds: 800));
          await tap('delete-account');
          await s.picture('delete');
        case AccountPreview.twice:
          await tap('conflicts');
          await s.picture('conflicts');
          final rows = find.byWidgetPredicate(
            (widget) =>
                widget.key is ValueKey<String> &&
                (widget.key! as ValueKey<String>).value.startsWith('conflict-'),
          );
          for (var i = 0; i < rows.evaluate().length; i++) {
            await s.app.tap(rows.at(i));
            await s.app.settle(frames: const Duration(milliseconds: 800));
            await s.picture('conflict-$i');
            await s.tester.binding.handlePopRoute();
            await s.app.settle(frames: const Duration(milliseconds: 800));
          }
        case _:
      }
      server.hold?.complete();
      server.hold = null;
      account.close();
    });
  }
}

/// A route on its record: not in the account, on its way, half there, there; and back.
Future<void> _aRoute(Shooter s, DemoLink link) async {
  final app = s.app, server = link.server;
  final routes = app.state.account.oneRoute;
  final start = DateTime.utc(2026, 12, 1, 6);
  final points = [
    for (var i = 0; i < 1200; i++)
      '<trkpt lat="${51.5 + 0.004 * sin(i / 190)}" lon="${-0.16 + 0.007 * cos(i / 190)}">'
          '<time>${start.add(Duration(seconds: i)).toIso8601String()}</time></trkpt>',
  ];
  final id = (await s.tester.runAsync(() async {
    final file = '<gpx><trk><type>running</type><trkseg>${points.join()}</trkseg></trk></gpx>';
    final answer = await app.core.importFile('file', 'run.gpx', utf8.encode(file));
    final id = (answer as ResponseImport).value.activities.single.record.id;
    await app.core.importRecords('file', [id]);
    return id;
  }))!;
  Future<void> settle() => app.settle(frames: const Duration(milliseconds: 800));
  Future<void> look(String name) => s.picture('route-$name', tall: 1000);
  final open = app.state.navigator.currentState!;

  open.push(MaterialPageRoute<void>(builder: (_) => CardioRecordScreen(id: id))).ignore();
  await settle();
  await look('keep');
  final hold = server.hold = Completer<void>();
  routes.keep(id).ignore();
  await s.tester.pump(const Duration(milliseconds: 300));
  await look('sending');
  server.offline = true;
  hold.complete();
  server.hold = null;
  await settle();
  await look('not-sent');
  server.offline = false;
  await s.tester.runAsync(() => routes.keep(id));
  await settle();
  await look('there');
  await s.leave();
  await settle();

  final cloud = link.server.accounts.values.first.routes.first['id']! as String;
  Future<void> sheet(String name) async {
    open.push(MaterialPageRoute<void>(builder: (_) => const CloudRoutesScreen())).ignore();
    await settle();
    await app.tap(find.byKey(Key('route-$cloud')));
    await settle();
    await s.picture('route-$name');
  }

  await sheet('here');
  await s.closeSheet();
  await s.leave();
  await settle();
  await s.tester.runAsync(() => app.core.deleteRoute(id));
  await sheet('bring');
  server.offline = true;
  await app.tap(find.byKey(const Key('route-bring')));
  await settle();
  await s.picture('route-bring-failed');
  server.offline = false;
  await s.closeSheet();
  await s.leave();
  await settle();
  await s.tester.runAsync(() => routes.remove(id));
}
