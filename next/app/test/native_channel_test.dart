// The real Rust core, built by hook/build.dart for the machine running the tests.
@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:fittin/bridge/channel.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/bridge/core_library.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory folder;
  late String database;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('fittin-channel-');
    database = '${folder.path}/fittin.db';
  });

  tearDown(() async {
    folder.deleteSync(recursive: true);
    // Every answer the core handed over was given back, also the ones nobody waited for.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(fittinLent(), 0);
  });

  test('the core answers, and what it saved is there after closing and reopening', () async {
    var core = Core(openCoreChannel(databasePath: database));
    final about = await core.about();
    expect(about.plans, hasLength(5));
    // The schema grows with each migration of the store; a fresh database has the newest.
    expect(about.schema, greaterThanOrEqualTo(3));
    expect((await core.settings()).unit, const WeightUnitKg());
    expect((await core.setUnit(const WeightUnitLbs())).unit, const WeightUnitLbs());
    await core.close();
    expect(File(database).existsSync(), isTrue);

    core = Core(openCoreChannel(databasePath: database));
    expect((await core.settings()).unit, const WeightUnitLbs());
    final load = await core.loadBar(const Weight(value: 224, unit: WeightUnitLbs()));
    expect(load.total, const Weight(value: 225, unit: WeightUnitLbs()));
    expect(load.perSide, const [
      PlateCount(plate: Weight(value: 45, unit: WeightUnitLbs()), count: 2),
    ]);
    await core.close();
  });

  test('many requests at once each get their own answer', () async {
    final core = Core(openCoreChannel(databasePath: database));
    final loads = await Future.wait([
      for (var i = 0; i < 200; i++)
        core.loadBar(Weight(value: 20.0 + 2.5 * i, unit: const WeightUnitKg())),
    ]);
    for (var i = 0; i < 200; i++) {
      expect(loads[i].wanted.value, 20.0 + 2.5 * i);
      expect(loads[i].total.value, 20.0 + 2.5 * i, reason: 'a standard rack loads every 2.5 kg');
    }
    await core.close();
  });

  test('a failure from the core arrives as CoreFailed', () async {
    final core = Core(openCoreChannel(databasePath: database));
    await expectLater(
      core.loadBar(const Weight(value: double.nan, unit: WeightUnitKg())),
      throwsA(isA<CoreFailed>().having((e) => e.failure, 'failure', isA<FailureBadRequest>())),
    );
    await core.close();
  });

  test('bytes that are not a request are answered with a failure, not silence', () async {
    final channel = openCoreChannel(databasePath: database);
    final answer = Response.bincodeDeserialize(await channel.send(Uint8List.fromList([9, 9])));
    expect(
      answer,
      isA<ResponseFailed>().having((r) => r.value, 'failure', isA<FailureBadRequest>()),
    );
    final empty = Response.bincodeDeserialize(await channel.send(Uint8List(0)));
    expect(empty, isA<ResponseFailed>());
    await channel.close();
  });

  test('a database that cannot be opened is reported on each request', () async {
    final core = Core(openCoreChannel(databasePath: '${folder.path}/missing/fittin.db'));
    for (var i = 0; i < 2; i++) {
      await expectLater(
        core.about(),
        throwsA(isA<CoreFailed>().having((e) => e.failure, 'failure', isA<FailureStorage>())),
      );
    }
    await core.close();
  });

  test('answers that arrive after close are still given back', () async {
    final channel = openCoreChannel(databasePath: database);
    await channel.send(const RequestAbout().bincodeSerialize());
    final late = [
      for (var i = 0; i < 100; i++) channel.send(const RequestSettings().bincodeSerialize()),
    ];
    final outcomes = Future.wait([
      for (final answer in late)
        answer.then<Object>((bytes) => bytes, onError: (Object error) => error),
    ]);
    // Block this isolate while the core answers, so the answers are on their way but not
    // yet received when the channel closes.
    sleep(const Duration(milliseconds: 300));
    expect(fittinLent(), 100, reason: 'the core has answered and Dart has not looked yet');
    await channel.close();
    expect(await outcomes, everyElement(isA<CoreUnavailable>()));
  });

  test('after close, and after another channel takes the core, requests fail at once', () async {
    final first = Core(openCoreChannel(databasePath: database));
    expect((await first.about()).plans, hasLength(5));
    final second = Core(openCoreChannel(databasePath: database));
    await expectLater(first.about(), throwsA(isA<CoreUnavailable>()));
    expect((await second.about()).plans, hasLength(5));
    await second.close();
    await second.close();
    await expectLater(second.about(), throwsA(isA<CoreUnavailable>()));
  });
}
