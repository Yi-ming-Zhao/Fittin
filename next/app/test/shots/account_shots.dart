import 'package:fittin/app/demo_account.dart';
import 'package:fittin/app/demo_server.dart';
import 'package:fittin/app/preview.dart';
import 'package:fittin/platform/transport.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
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
