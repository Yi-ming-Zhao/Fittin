/// `?demo=next&account=in`: the made-up lifter with an account on a [DemoServer], so that
/// every state of the account can be looked at.
library;

import 'dart:async';
import 'dart:convert';

import '../bridge/core.dart';
import '../platform/platform.dart';
import '../platform/secrets.dart';
import '../platform/transport.dart';
import 'account.dart';
import 'demo_server.dart';
import 'preview.dart';

const _lifter = 'lifter@example.com', _other = 'partner@example.com';
const _password = 'made-up-password';
const _tablet = 'demo-tablet', _browser = 'demo-browser';

class DemoLink extends AccountLink {
  DemoLink(this.show)
    : super(
        transport: DemoServer(),
        secrets: MemorySecrets(),
        address: show == null ? '' : 'https://fittin.example.com',
      );

  /// Null: there is no server in this version.
  final AccountPreview? show;

  DemoServer get server => transport as DemoServer;

  /// After the demo of the core was filled.
  Future<void> fill(Core core, Device device, String language) async {
    final show = this.show;
    if (show == null) return;
    final zh = language == 'zh';
    final account = server.add(_lifter, _password);
    if (show == AccountPreview.out) return;
    final owner = show == AccountPreview.other ? server.add(_other, _password) : account;
    account.sessions['cookie'] = null;
    await store.write('account.refresh', 'cookie');
    device.prefs['account'] = {'id': account.id, 'email': account.email};

    await core.openAccount(
      AccountOwner(id: owner.id, email: owner.email),
      device: 'demo-phone',
      deviceName: zh ? 'Android 手机' : 'Android phone',
    );
    await _sync(core, owner);
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final (id, name, ago) in [
      (_tablet, zh ? '平板' : 'Tablet', const Duration(hours: 3)),
      (_browser, zh ? '浏览器' : 'Browser', const Duration(days: 2)),
    ]) {
      owner.devices[id] = {'id': id, 'name': name, 'seen_at': now - ago.inMilliseconds};
    }
    if (show == AccountPreview.twice) _changeTwice(owner, now, zh);
    await _sync(core, owner);
    _uploadRoutes(account, zh);

    switch (show) {
      case AccountPreview.offline:
        // Something that waits.
        await core.saveGym(
          'gym:demo',
          (await core.gyms()).first.form.copyWith(name: 'Iron House 2'),
        );
        server.offline = true;
      case AccountPreview.syncing:
        server.hold = Completer();
      case AccountPreview.broken:
        server.broken = const ServerAnswer(500, '');
      case AccountPreview.again:
        server.signEverybodyOut();
      default:
    }
  }

  Future<void> _sync(Core core, DemoAccount account) async {
    while (true) {
      final call = await core.syncCall();
      final answer = server.sync(account, jsonDecode(call.body) as Map<String, Object?>);
      if (!(await core.syncAnswer(answer.status, answer.body)).more) return;
    }
  }

  /// A set, a note and a gym, each on two devices that did not know of each other.
  void _changeTwice(DemoAccount account, int now, bool zh) {
    final read = account.events.length;
    void say(String device, String kind, String key, String? item, Object? body) =>
        account.events.add({
          'id': item == null ? '$device:${account.events.length}' : '$kind:$key:$item',
          'kind': kind,
          'key': key,
          'item': ?item,
          'base': read,
          'device': device,
          'at': now - const Duration(hours: 4).inMilliseconds + account.events.length * 60000,
          'format': 1,
          'body': body,
        });

    final commands = account.events.where((event) => event['kind'] == 'command').toList();
    Map<String, Object?>? set;
    String? workout;
    for (final event in commands) {
      for (final change in (event['body']! as Map)['changes'] as List) {
        if (change case {'record': final Map<String, Object?> record}) {
          set = record;
          workout = event['key']! as String;
        }
      }
    }
    if (set != null && workout != null) {
      final done = set['done']! as Map<String, Object?>;
      final reps = done['reps']! as num;
      void command(String device, Object change) =>
          say(device, 'command', workout!, '$device-${account.events.length}', {
            'changes': [change],
          });
      command(_tablet, {
        'record': {
          ...set,
          'done': {...done, 'reps': reps + 1},
        },
      });
      command(_browser, {
        'record': {
          ...set,
          'done': {...done, 'reps': reps + 2},
        },
      });
      command(_tablet, {
        'note': {
          'on': 'workout',
          'text': zh ? '睡得不好，但卧推很顺。' : 'Slept badly, but the bench felt good.',
        },
      });
      command(_browser, {
        'note': {'on': 'workout', 'text': zh ? '肩膀有点紧。' : 'Shoulder a bit tight.'},
      });
    }
    for (final event in [...account.events]) {
      if (event['kind'] != 'gym' || event['key'] != 'gym:garage') continue;
      final body = event['body']! as Map<String, Object?>;
      final gym = body['doc']! as Map<String, Object?>;
      for (final (device, name) in [
        (_tablet, zh ? '家里的车库' : 'Home garage'),
        (_browser, zh ? '车库健身房' : 'Garage gym'),
      ]) {
        say(device, 'gym', 'gym:garage', null, {
          ...body,
          'doc': {...gym, 'name': name},
        });
      }
      break;
    }
  }

  void _uploadRoutes(DemoAccount account, bool zh) {
    final names = zh ? ['晨跑', '河边慢跑', '骑车上班'] : ['Morning run', 'River loop', 'Ride to work'];
    final day = DateTime.now().toUtc().subtract(const Duration(days: 16));
    for (final (i, (meters, seconds)) in const [
      (5290.0, 1690),
      (8120.0, 2810),
      (11840.0, 2100),
    ].indexed) {
      account.routes.add({
        'id': 'cardio-record:$i',
        'version': 1,
        'incomplete': false,
        'activityName': names[i],
        'startedAt': day.subtract(Duration(days: i * 6)).toIso8601String(),
        'activeMilliseconds': seconds * 1000,
        'distanceMeters': meters,
      });
    }
    account.routes.add({'id': 'cardio-record:x', 'version': 0, 'incomplete': true});
  }
}
