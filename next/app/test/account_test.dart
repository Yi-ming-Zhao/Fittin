// The account on the real core, with a server in memory: signing in, syncing two devices,
// what two of them changed, and every way it can go wrong.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fittin/app/account.dart';
import 'package:fittin/app/account_strings.dart';
import 'package:fittin/app/demo_account.dart';
import 'package:fittin/app/demo_server.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/app/preview.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/me/account_screen.dart';
import 'package:fittin/features/me/cloud_routes_screen.dart';
import 'package:fittin/features/me/conflicts_screen.dart';
import 'package:fittin/platform/secrets.dart';
import 'package:fittin/platform/transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _address = 'https://fittin.example.com';
const _email = 'lifter@example.com', _password = 'made-up-password';

/// The app of a test with a server, and an account on it.
class _App {
  _App._(this.app, this.server, this.secrets);

  final Harness app;
  final DemoServer server;
  final MemorySecrets secrets;

  static Future<_App> start(
    WidgetTester tester, {
    String language = 'en',
    Size size = const Size(390, 844),
    String address = _address,
    CoreChannel Function(CoreChannel real)? wrap,
  }) async {
    final server = DemoServer(), secrets = MemorySecrets(safe: true);
    server.add(_email, _password);
    final app = await Harness.start(
      tester,
      language: language,
      size: size,
      wrap: wrap,
      link: AccountLink(transport: server, secrets: secrets, address: address),
    );
    return _App._(app, server, secrets);
  }

  WidgetTester get tester => app.tester;
  AccountController get account => app.state.account;
  DemoAccount get mine => server.accounts[_email]!;

  String ac(String key, [Map<String, Object?> values = const {}]) => app.state.s.ac(key, values);
  String acn(String key, int n) => app.state.s.acn(key, n);

  Future<T> ask<T>(Future<T> Function() action) async => (await tester.runAsync(action)) as T;

  /// Until nothing goes on, neither here nor with the server.
  Future<void> settle() async {
    for (var i = 0; i < 200; i++) {
      await app.settle(frames: const Duration(milliseconds: 400));
      if (!account.syncing || server.hold != null) return;
    }
    fail('it never ends');
  }

  Future<void> tap(Finder finder) async {
    await app.tap(finder);
    await settle();
  }

  Future<void> tapKey(String key) async {
    await app.show(find.byKey(Key(key)));
    await tap(find.byKey(Key(key)));
  }

  Future<void> open() async {
    await app.openTab('me');
    await app.show(find.byKey(const Key('me-account')));
    await tapKey('me-account');
    await app.settle(frames: const Duration(milliseconds: 800));
    expect(find.byType(AccountScreen), findsOneWidget);
  }

  Future<void> type(String key, String text) async {
    await app.show(find.byKey(Key(key)));
    final field = find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(EditableText),
      matchRoot: true,
    );
    await tester.enterText(field, text);
    await tester.pump();
  }

  /// Signs in through the page.
  Future<void> signIn({String email = _email, String password = _password}) async {
    await type('email-field', email);
    await type('password-field', password);
    await tapKey('sign-in');
  }

  /// Without the page.
  Future<void> signedIn() async {
    expect(await ask(() => account.signIn(_email, _password, create: false)), null);
    await settle();
  }

  /// Asked by the app itself, so that its timers go with the clock of the test.
  Future<void> sync() async {
    unawaited(account.sync());
    await settle();
  }

  /// Everything that runs on its own stops, so that no timer is left.
  void stop() => account.close();
}

/// The real core on a full disk: it cannot open an account.
class _FullDisk implements CoreChannel {
  _FullDisk(this.real);
  final CoreChannel real;
  bool full = true;

  @override
  Future<Uint8List> send(Uint8List request) async =>
      full && Request.bincodeDeserialize(request) is RequestOpenAccount
      ? const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize()
      : await real.send(request);

  @override
  Future<void> close() => real.close();
}

/// Another device of the account. There is one core in a process, so this one only says what
/// a core would have sent; two real cores meet in the tests of `fittin-sync`.
class _Other {
  _Other(this.account, this.name) {
    account.devices[id] = {
      'id': id,
      'name': name,
      'seen_at': DateTime.now().millisecondsSinceEpoch,
    };
  }

  final DemoAccount account;
  final String name;
  final id = newId();

  /// How far it had read when it wrote this. By default it knows everything.
  void say(String kind, String key, Object body, {String? item, int? base}) => account.events.add({
    'id': item == null ? '$id:${account.events.length}' : '$kind:$key:$item',
    'kind': kind,
    'key': key,
    'item': ?item,
    'base': base ?? account.events.length,
    'device': id,
    'at': DateTime.now().millisecondsSinceEpoch,
    'format': 1,
    'body': body,
  });

  /// The same set as in [event], with other [reps].
  void record(Map<String, Object?> event, int reps) {
    final command = event['body']! as Map<String, Object?>;
    final change = (command['changes']! as List).single as Map<String, Object?>;
    final record = change['record']! as Map<String, Object?>;
    final done = record['done']! as Map<String, Object?>;
    say(
      'command',
      event['key']! as String,
      {
        ...command,
        'changes': [
          {
            'record': {
              ...record,
              'done': {...done, 'reps': reps},
            },
          },
        ],
      },
      item: newId(),
      base: (event['base']! as num).toInt(),
    );
  }
}

/// A workout that is open, with the first set of [reps].
Future<WorkoutView> _record(Core core, String workout, String set, int reps) => core.command(
  workout: workout,
  id: newId(),
  changes: [
    ChangeRecord(
      set: set,
      done: DoneSet(weight: kg(100), reps: reps),
    ),
  ],
);

void main() {
  setUpAll(loadFonts);

  test('both languages say the same things', () {
    expect(accountWords.zh.keys.toSet(), accountWords.en.keys.toSet());
    final names = RegExp(r'\{\w+\}');
    for (final MapEntry(:key, value: en) in accountWords.en.entries) {
      Set<String?> of(String text) => {for (final match in names.allMatches(text)) match[0]};
      expect(of(accountWords.zh[key]!), of(en), reason: key);
    }
  });

  test('a password only goes to an encrypted address, or to this very device', () {
    expect(serverAddress('https://fittin.example.com/')?.toString(), 'https://fittin.example.com');
    expect(
      serverAddress(' https://example.com/fittin/ ')?.toString(),
      'https://example.com/fittin',
    );
    expect(serverAddress('http://localhost:8080'), isNotNull);
    for (final bad in [
      '',
      'fittin.example.com',
      'http://fittin.example.com',
      'ftp://a.b',
      'https://',
    ]) {
      expect(serverAddress(bad), null, reason: bad);
    }
  });

  group('without a server', () {
    for (final language in ['en', 'zh']) {
      testWidgets('the page says so in one sentence, and nothing is asked: $language', (
        tester,
      ) async {
        final t = await _App.start(tester, language: language, address: '');
        await t.app.openTab('me');
        await t.app.show(find.byKey(const Key('me-account')));
        expect(find.text(t.ac('rowNone')), findsOneWidget, reason: screenText());
        await t.open();
        expect(find.text(t.ac('noneTitle')), findsOneWidget);
        expect(find.text(t.ac('noneBody')), findsOneWidget);
        expect(find.byKey(const Key('sign-in')), findsNothing);
        await t.app.startProgram();
        await t.app.finishDay();
        await tester.pump(const Duration(minutes: 10));
        expect(t.server.asked, isEmpty);
      });
    }

    testWidgets('a lifter can name their own', (tester) async {
      final t = await _App.start(tester, address: '');
      await t.open();
      await t.tapKey('own-server');
      await t.type('server-field', 'http://fittin.example.com');
      await t.tapKey('server-save');
      expect(find.text(t.ac('ownServerBad')), findsOneWidget);
      await t.type('server-field', _address);
      await t.tapKey('server-save');
      await t.app.settle(frames: const Duration(milliseconds: 800));
      expect(t.app.device.prefs['server'], _address);
      await t.signIn();
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      t.stop();
    });
  });

  group('signing in', () {
    testWidgets('data of this account that comes back is on the screen at once', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      await t.sync();
      await t.ask(() => t.account.signOut().then((_) => true));
      // Somebody else, who then deletes their account: what is here belongs to nobody.
      t.server.add('other@example.com', _password);
      await t.ask(
        () => t.account.signIn('other@example.com', _password, create: false).then((_) => true),
      );
      await t.settle();
      expect(t.account.other, isNotNull);
      await t.ask(() => t.account.switchHere().then((_) => true));
      await t.settle();
      expect(t.app.state.home!.run, null);
      expect(
        await t.ask(() => t.account.deleteAccount(_password).then((left) => left == null)),
        true,
      );
      await t.settle();
      await t.signedIn();
      expect(t.app.state.home!.run, isNotNull, reason: screenText());
      t.stop();
    });

    for (final language in ['en', 'zh']) {
      testWidgets('without a backup nothing changes, and the page says why: $language', (
        tester,
      ) async {
        late _FullDisk disk;
        final t = await _App.start(
          tester,
          language: language,
          wrap: (real) => disk = _FullDisk(real),
        );
        await t.signedIn();
        await t.open();
        expect(find.text(t.ac('noBackupTitle')), findsOneWidget, reason: screenText());
        expect(find.text(t.ac('noBackupBody')), findsOneWidget);
        expect(find.text(t.ac('serverTitle')), findsNothing);
        disk.full = false;
        await t.app.tapText(t.ac('retry'));
        await t.settle();
        expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
        t.stop();
      });
    }

    testWidgets('what is missing or wrong is said under its field', (tester) async {
      final t = await _App.start(tester);
      await t.open();
      await t.tapKey('sign-in');
      expect(find.text(t.ac('needEmail')), findsOneWidget);
      expect(find.text(t.ac('needPassword')), findsOneWidget);
      expect(t.server.asked, isEmpty);
      await t.signIn(password: 'not the password');
      expect(find.text(t.ac('errWrong')), findsOneWidget, reason: screenText());
      t.server.offline = true;
      await t.signIn();
      expect(find.text(t.ac('errOffline')), findsOneWidget);
      expect(t.account.user, null);
      t.server.offline = false;
      t.server.broken = const ServerAnswer(200, '<html>Welcome to Gym Wi-Fi</html>');
      await t.signIn();
      expect(find.text(t.ac('errServer')), findsOneWidget);
      expect(t.account.user, null);
      t.server.broken = null;
      await t.signIn();
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      t.stop();
    });

    testWidgets('a new account needs a longer password and a new address', (tester) async {
      final t = await _App.start(tester);
      await t.open();
      await t.app.tapText(t.ac('create'));
      await t.signIn(email: 'new@example.com', password: 'short');
      expect(find.text(t.ac('needLonger')), findsOneWidget);
      expect(t.server.asked, isEmpty);
      await t.signIn();
      expect(find.text(t.ac('errTaken')), findsOneWidget, reason: screenText());
      await t.signIn(email: 'new@example.com');
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      expect(t.server.accounts.keys, contains('new@example.com'));
      t.stop();
    });

    testWidgets('the password is not kept, and the token only in the safe place', (tester) async {
      final t = await _App.start(tester);
      await t.app.startProgram();
      await t.open();
      await t.signIn();
      expect(t.app.device.prefs['account'], {'id': t.mine.id, 'email': _email});
      expect(await t.secrets.read('account.refresh'), t.mine.sessions.keys.single);
      final kept = [
        jsonEncode(t.app.device.prefs),
        jsonEncode(t.mine.events),
        for (final file in t.app.folder.listSync(recursive: true).whereType<File>())
          latin1.decode(file.readAsBytesSync()),
      ];
      for (final text in kept) {
        expect(text, isNot(contains(_password)));
        expect(text, isNot(contains('refresh-')));
        expect(text, isNot(contains('access-')));
      }
      t.stop();
    });

    testWidgets('a browser keeps no token itself', (tester) async {
      final t = await _App.start(tester);
      t.app.device.isWeb = true;
      await t.signedIn();
      expect(await t.secrets.read('account.refresh'), null);
      t.stop();
    });
  });

  group('syncing', () {
    testWidgets('a workout is in the account a moment after it was done', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      final day = await t.app.finishDay();
      t.account.asked(const RequestHome());
      await tester.pump(const Duration(seconds: 4));
      await t.settle();
      expect(t.mine.events.map((event) => event['id']), contains('workout:${day.id}'));
      await t.open();
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      expect(find.text(t.ac('deviceAndroid')), findsOneWidget);
      expect(find.textContaining('Synced today, '), findsWidgets, reason: screenText());
      t.stop();
    });

    testWidgets('what the other device did shows without a tap', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      _Other(
        t.mine,
        'Tablet',
      ).say('setting', 'display_name', {'value': 'Alex', 'updated_at_ms': 1});
      // The app comes to the front again.
      await tester.pump(const Duration(seconds: 5));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3100)));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.settle();
      expect(t.app.state.settings?.displayName, 'Alex');
      t.stop();
    });

    testWidgets('without a connection everything waits, and says so', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      t.server.offline = true;
      await t.app.finishDay();
      await t.sync();
      await t.open();
      expect(find.text(t.ac('offlineTitle')), findsOneWidget, reason: screenText());
      expect(find.textContaining(t.acn('workouts', 1)), findsOneWidget, reason: screenText());
      expect(find.text(t.ac('retry')), findsOneWidget);
      t.server.offline = false;
      // It tries again by itself.
      await tester.pump(const Duration(seconds: 61));
      await t.settle();
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      t.stop();
    });

    testWidgets('while it goes on, and when the server has a problem', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.open();
      final hold = t.server.hold = Completer<void>();
      await t.tapKey('sync-now');
      expect(find.text(t.ac('syncingTitle')), findsOneWidget, reason: screenText());
      t.server.broken = const ServerAnswer(500, '');
      t.server.hold = null;
      hold.complete();
      await t.settle();
      expect(find.text(t.ac('serverTitle')), findsOneWidget, reason: screenText());
      t.server.broken = null;
      await t.tapKey('sync-now');
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      t.stop();
    });

    testWidgets('an access token that ended is renewed, a session that ended asks again', (
      tester,
    ) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      t.server.letAccessEnd();
      await t.ask(t.account.sync);
      await t.settle();
      expect(t.account.trouble, null);
      final sent = t.mine.events.length;
      t.server.signEverybodyOut();
      await t.app.finishDay();
      await t.ask(t.account.sync);
      await t.open();
      expect(find.text(t.ac('againTitle')), findsOneWidget, reason: screenText());
      expect(find.byKey(const Key('sign-in-or-create')), findsNothing);
      await t.type('password-field', _password);
      await t.tapKey('sign-in');
      expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
      expect(t.mine.events.length, greaterThan(sent), reason: 'the workout done since is sent');
      t.stop();
    });
  });

  group('changed twice', () {
    /// Two devices that wrote something else for the same set, and for the note.
    Future<(_App, String, String)> twice(WidgetTester tester, {String language = 'en'}) async {
      final t = await _App.start(tester, language: language);
      await t.signedIn();
      await t.app.startProgram();
      late String workout, set;
      await t.ask(() async {
        final view = await t.app.core.startWorkout(id: newId(), day: 0);
        workout = view.id;
        set = view.entries.first.sets.firstWhere((set) => set.role is RoleWork).id;
        await t.account.sync();
        await _record(t.app.core, workout, set, 5);
        await t.account.sync();
        final command = t.mine.events.lastWhere((event) => event['kind'] == 'command');
        _Other(t.mine, 'Tablet').record(command, 4);
        await t.account.sync();
      });
      await t.settle();
      return (t, workout, set);
    }

    testWidgets('both are shown, and the choice goes to the account', (tester) async {
      final (t, workout, set) = await twice(tester);
      await t.app.openTab('me');
      await t.app.show(find.byKey(const Key('me-account')));
      expect(find.text(t.acn('rowLook', 1)), findsOneWidget, reason: screenText());
      await t.open();
      await t.tapKey('conflicts');
      await t.app.settle(frames: const Duration(milliseconds: 800));
      expect(find.byType(ConflictsScreen), findsOneWidget);
      // The one the account got last counts until the lifter chose.
      expect(find.text('4 × 100\u00a0kg or 5 × 100\u00a0kg'), findsOneWidget, reason: screenText());
      await t.tap(find.text('4 × 100\u00a0kg or 5 × 100\u00a0kg'));
      expect(find.textContaining('This device, today'), findsOneWidget, reason: screenText());
      await t.tap(find.text('5 × 100\u00a0kg'));
      await t.tapKey('keep-this');
      expect(find.text(t.ac('twiceNone')), findsOneWidget, reason: screenText());
      await t.sync();
      final view = await t.ask(() => t.app.core.workout(workout));
      final done = view.entries.first.sets.firstWhere((one) => one.id == set).done!;
      expect(done.reps, 5);
      expect(await t.ask(t.app.core.conflicts), isEmpty);
      expect(t.mine.events.map((event) => event['kind']), contains('settled'));
      t.stop();
    });

    testWidgets('both can be kept', (tester) async {
      final (t, workout, _) = await twice(tester, language: 'zh');
      await t.open();
      await t.tapKey('conflicts');
      await t.app.settle(frames: const Duration(milliseconds: 800));
      expect(find.text('4 × 100\u00a0kg 或 5 × 100\u00a0kg'), findsOneWidget, reason: screenText());
      await t.tap(find.text('4 × 100\u00a0kg 或 5 × 100\u00a0kg'));
      await t.tap(find.text('5 × 100\u00a0kg'));
      await t.tapKey('keep-both');
      expect(find.text(t.ac('twiceNone')), findsOneWidget, reason: screenText());
      final view = await t.ask(() => t.app.core.workout(workout));
      final reps = [
        for (final set in view.entries.first.sets)
          if (set.done case final done?) done.reps,
      ];
      expect(reps..sort(), [4, 5]);
      t.stop();
    });
  });

  testWidgets('somebody else’s training is put aside, and comes back', (tester) async {
    final t = await _App.start(tester);
    t.server.add('partner@example.com', _password);
    await t.signedIn();
    await t.app.startProgram();
    await t.app.finishDay();
    await t.ask(t.account.sync);
    await t.open();
    await t.tapKey('sign-out');
    expect(find.text(t.ac('outOwner', {'email': _email})), findsOneWidget, reason: screenText());
    await t.signIn(email: 'partner@example.com');
    expect(find.text(t.ac('otherTitle')), findsOneWidget, reason: screenText());
    expect(find.text(t.ac('otherBody', {'email': _email})), findsOneWidget);
    expect((await t.ask(() => t.app.core.history())), isNotEmpty);
    await t.tapKey('switch-account');
    // The app starts again with the training of the other one.
    await t.open();
    expect(find.text(t.ac('okTitle')), findsOneWidget, reason: screenText());
    expect((await t.ask(() => t.app.core.history())), isEmpty);
    expect(t.server.accounts['partner@example.com']!.events, isEmpty);
    await t.tapKey('sign-out');
    await t.signIn();
    await t.tapKey('switch-account');
    expect((await t.ask(() => t.app.core.history())), hasLength(1));
    t.stop();
  });

  group('leaving', () {
    testWidgets('signing out keeps the training and forgets the token', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      await t.app.finishDay();
      await t.open();
      await t.tapKey('sign-out');
      expect(t.account.user, null);
      expect(await t.secrets.read('account.refresh'), null);
      expect(t.mine.sessions, isEmpty);
      expect((await t.ask(() => t.app.core.history())), hasLength(1));
      final asked = t.server.asked.length;
      await t.app.finishDay();
      await tester.pump(const Duration(minutes: 5));
      expect(t.server.asked, hasLength(asked), reason: 'nothing is sent any more');
    });

    testWidgets('deleting the account asks for the password and keeps the training', (
      tester,
    ) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      await t.app.finishDay();
      await t.open();
      await t.tapKey('delete-account');
      await t.type('delete-password', 'not the password');
      await t.tapKey('delete-account-yes');
      expect(find.text(t.ac('errWrongOnly')), findsOneWidget, reason: screenText());
      expect(t.server.accounts, contains(_email));
      await t.type('delete-password', _password);
      await t.tapKey('delete-account-yes');
      expect(t.server.accounts, isEmpty);
      expect(t.account.user, null);
      expect(find.text(t.ac('outBody')), findsOneWidget, reason: screenText());
      expect((await t.ask(() => t.app.core.history())), hasLength(1));
      t.stop();
    });

    testWidgets('another device can be signed out', (tester) async {
      final t = await _App.start(tester);
      await t.signedIn();
      final other = _Other(t.mine, 'Old phone');
      t.mine.sessions['refresh of the old phone'] = other.id;
      await t.ask(t.account.sync);
      await t.open();
      await t.tap(find.text('Old phone'));
      await t.tapKey('sheet-yes');
      expect(find.text('Old phone'), findsNothing, reason: screenText());
      expect(t.mine.sessions, hasLength(1), reason: 'this device stays signed in');
      t.stop();
    });

    testWidgets('deleting everything here signs out first, so the account keeps its own', (
      tester,
    ) async {
      final t = await _App.start(tester);
      await t.signedIn();
      await t.app.startProgram();
      await t.app.finishDay();
      await t.ask(t.account.sync);
      final sent = t.mine.events.length;
      await t.app.openTab('me');
      await t.app.show(find.byKey(const Key('me-data')));
      await t.tapKey('me-data');
      await t.app.settle(frames: const Duration(milliseconds: 800));
      expect(find.text(t.ac('pAccount')), findsOneWidget, reason: screenText());
      await t.tapKey('delete-all');
      await t.tapKey('delete-all-yes');
      await tester.tap(find.text('Delete everything').last);
      await t.settle();
      expect(t.account.user, null);
      expect(t.mine.events, hasLength(sent));
      expect((await t.ask(() => t.app.core.history())), isEmpty);
      t.stop();
    });
  });

  group('cardio routes in the account', () {
    Map<String, Object?> route(int i, {bool complete = true}) => {
      'id': 'cardio-record:$i',
      'version': complete ? 1 : 0,
      'incomplete': !complete,
      if (complete) ...{
        'activityName': 'Run $i',
        'startedAt': '2026-12-0${i}T07:00:00.000Z',
        'activeMilliseconds': 1690000,
        'distanceMeters': 5290.4,
      },
    };

    Future<_App> open(WidgetTester tester, List<Map<String, Object?>> routes) async {
      final t = await _App.start(tester);
      t.mine.routes.addAll(routes);
      t.server.routePage = 2;
      await t.signedIn();
      await t.open();
      await t.tapKey('cloud-routes');
      await t.app.settle(frames: const Duration(milliseconds: 800));
      expect(find.byType(CloudRoutesScreen), findsOneWidget);
      return t;
    }

    testWidgets('they are listed page by page and deleted one by one', (tester) async {
      final t = await open(tester, [route(3), route(2), route(1, complete: false)]);
      expect(find.text('Run 3'), findsOneWidget, reason: screenText());
      expect(find.text('5.29 km'), findsNWidgets(2));
      expect(find.text(t.ac('cloudBroken')), findsNothing);
      await t.tapKey('routes-more');
      expect(find.text(t.ac('cloudBroken')), findsOneWidget, reason: screenText());
      expect(find.byKey(const Key('routes-more')), findsNothing);
      await t.tap(find.text('Run 2'));
      await t.tapKey('route-delete');
      expect(find.text('Run 2'), findsNothing);
      expect(t.mine.routes.map((route) => route['id']), ['cardio-record:3', 'cardio-record:1']);
      t.stop();
    });

    testWidgets('none, and not to be reached', (tester) async {
      final t = await open(tester, []);
      expect(find.text(t.ac('cloudNone')), findsOneWidget, reason: screenText());
      await tester.binding.handlePopRoute();
      await t.app.settle(frames: const Duration(milliseconds: 800));
      t.server.offline = true;
      await t.tapKey('cloud-routes');
      await t.app.settle(frames: const Duration(milliseconds: 800));
      expect(find.text(t.ac('errCloud')), findsOneWidget, reason: screenText());
      t.server.offline = false;
      await t.app.tapText(t.ac('retry'));
      expect(find.text(t.ac('cloudNone')), findsOneWidget, reason: screenText());
      t.stop();
    });
  });

  for (final language in ['en', 'zh']) {
    testWidgets('every state fits 320 px at 1.3 times the text: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final link = DemoLink(AccountPreview.twice);
      final app = await Harness.start(
        tester,
        language: language,
        size: phones['320x640']!,
        link: link,
      );
      await app.startProgram();
      await app.finishDay();
      final gym = (await tester.runAsync(app.core.gyms))!.first.form.copyWith(name: 'Garage');
      await tester.runAsync(() => app.core.saveGym('gym:garage', gym));
      final account = app.state.account, server = link.server;
      await tester.runAsync(() => link.fill(app.core, app.device, language));
      await tester.runAsync(account.sync);
      await app.settle();

      /// The whole page, screen by screen: an overflow is an error by itself.
      Future<void> look(String where) async {
        final list = find.byType(Scrollable).last;
        for (var i = 0; i < 12; i++) {
          expectTargets(tester, where);
          final position = tester.state<ScrollableState>(list).position;
          if (position.pixels >= position.maxScrollExtent) break;
          position.jumpTo((position.pixels + 420).clamp(0, position.maxScrollExtent));
          await tester.pump();
        }
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pump();
      }

      Future<void> page(String key, {bool sheet = false}) async {
        await app.show(find.byKey(Key(key)));
        await app.tap(find.byKey(Key(key)));
        await app.settle(frames: const Duration(milliseconds: 800));
        if (sheet) {
          expectTargets(tester, key);
        } else {
          await look(key);
        }
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await app.settle(frames: const Duration(milliseconds: 800));
      }

      await app.openTab('me');
      await page('me-account');
      await page('conflicts');
      final rows = find.byWidgetPredicate(
        (widget) => switch (widget.key) {
          ValueKey<String>(:final value) => value.startsWith('conflict-'),
          _ => false,
        },
      );
      expect(rows, findsNWidgets(3), reason: 'a set, a note and a gym');
      for (final row in rows.evaluate().toList()) {
        await page((row.widget.key! as ValueKey<String>).value, sheet: true);
        await back();
      }
      await back();
      await page('cloud-routes');
      await page('route-cardio-record:0', sheet: true);
      await back();
      await back();
      await page('device-demo-tablet', sheet: true);
      await back();
      await page('delete-account', sheet: true);
      await back();
      for (final (state, change) in [
        ('offline', () => server.offline = true),
        ('broken', () => server.broken = const ServerAnswer(500, '')),
        ('signed out elsewhere', server.signEverybodyOut),
      ]) {
        change();
        await tester.runAsync(account.sync);
        await app.settle();
        await look(state);
        server
          ..offline = false
          ..broken = null;
      }
      await tester.runAsync(account.signOut);
      await app.settle();
      await look('signed out');
      await page('own-server', sheet: true);
      await back();
      await app.tapText(app.state.s.ac('create'));
      await look('a new account');
      account.close();
    });
  }
}
