import 'dart:typed_data';

import 'package:fittin/bridge/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_channel.dart';

class _Scripted implements CoreChannel {
  _Scripted(this.reply);
  final Response reply;

  @override
  Future<Uint8List> send(Uint8List request) async => reply.bincodeSerialize();

  @override
  Future<void> close() async {}
}

void main() {
  test('each call sends its request and returns the matching answer', () async {
    final channel = FakeChannel();
    final core = Core(channel);

    expect((await core.about()).plans.map((plan) => plan.id), ['gzclp', 'tsa']);
    expect((await core.settings()).unit, const WeightUnitKg());
    expect((await core.setUnit(const WeightUnitLbs())).unit, const WeightUnitLbs());
    expect((await core.settings()).unit, const WeightUnitLbs());
    final load = await core.loadBar(const Weight(value: 224, unit: WeightUnitLbs()));
    expect(load.total, const Weight(value: 225, unit: WeightUnitLbs()));

    expect(channel.asked, const [
      RequestAbout(),
      RequestSettings(),
      RequestSetUnit(unit: WeightUnitLbs()),
      RequestSettings(),
      RequestLoadBar(wanted: Weight(value: 224, unit: WeightUnitLbs())),
    ]);
  });

  test('a failure answer is thrown with the failure inside', () async {
    final core = Core(FakeChannel());
    await expectLater(
      core.loadBar(const Weight(value: -1, unit: WeightUnitKg())),
      throwsA(
        isA<CoreFailed>().having(
          (error) => error.failure,
          'failure',
          const FailureBadRequest(detail: 'not a weight'),
        ),
      ),
    );
  });

  test('an answer of the wrong kind is an error, not a wrong value', () async {
    final core = Core(
      _Scripted(
        const ResponseSettings(
          value: Settings(
            unit: WeightUnitKg(),
            language: 'en',
            formula: FormulaEpley(),
            restSound: true,
            restVibration: true,
            palettes: [],
          ),
        ),
      ),
    );
    expect((await core.settings()).unit, const WeightUnitKg());
    await expectLater(core.about(), throwsStateError);
  });

  test('an unreachable core is reported as unavailable', () async {
    final channel = FakeChannel()..unavailable = 'open in another tab';
    await expectLater(
      Core(channel).about(),
      throwsA(isA<CoreUnavailable>().having((e) => e.detail, 'detail', 'open in another tab')),
    );
    final closed = Core(FakeChannel());
    await closed.close();
    await expectLater(closed.settings(), throwsA(isA<CoreUnavailable>()));
  });
}
