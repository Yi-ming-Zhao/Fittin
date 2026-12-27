import 'dart:convert';
import 'dart:io';

import 'package:fittin/platform/model_calls.dart';
import 'package:fittin/platform/secrets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// The stand-in model (`tool/fake_model.py`), without a network: its answers come at once.
/// [held]: the next answers wait in [out], to see the assistant at work.
class _StandIn implements ModelCalls {
  bool held = false;

  @override
  Stream<String> send({required String url, required String key, required String body}) async* {
    if (held) {
      await Future<void>.delayed(const Duration(days: 1));
    }
    final request = File('${Directory.systemTemp.path}/fittin-shots-$pid.json')
      ..writeAsStringSync(body);
    final answer = Process.runSync(
      'python3',
      ['tool/fake_model.py', '--answer', request.path],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    request.deleteSync();
    if (answer.exitCode != 0) throw StateError('${answer.stderr}');
    yield '${answer.stdout}';
  }
}

/// The AI tab: without a model, connecting one, a question with a chart, proposals.
void main() => shots('agent', (s) async {
  final (tester, app) = (s.tester, s.app);
  final zh = app.state.s.zh;
  final model = _StandIn();
  modelCalls = model;
  secrets = MemorySecrets();
  Future<void> ask(String en, String zhText) async {
    await tester.enterText(find.byKey(const Key('ask-field')), zh ? zhText : en);
    await tester.pump();
    await tester.tap(find.byKey(const Key('ask-send')));
    await app.settle();
  }

  Future<void> type(String field, String text) async {
    await app.show(find.byKey(Key(field)));
    await tester.enterText(find.byKey(Key(field)), text);
    await tester.pump();
  }

  await app.openTab('ai');
  await s.picture('01-welcome');
  await app.tap(find.byKey(const Key('connect-model')));
  await s.picture('02-settings', tall: 1500);
  await type('agent-address', 'https://models.example/v1');
  await type('agent-model', 'large-model-2');
  await type('agent-key', 'a-made-up-key');
  await app.tap(find.byKey(const Key('agent-save')));
  await s.picture('03-settings-works', tall: 1500);
  await app.tap(find.byKey(const Key('agent-save')));
  await s.picture('04-begin');
  await ask('Is my squat still going up?', '我的深蹲还在进步吗？');
  await s.picture('05-chart');
  await app.tap(find.byKey(const Key('chat-new')));
  await ask('My bench press feels too heavy. Can we go lighter?', '卧推感觉太重了，能降一点吗？');
  await s.picture('06-proposal');
  await app.tap(find.byKey(const Key('proposal-yes')));
  await s.picture('07-confirmed');
  await app.tap(find.byKey(const Key('chat-new')));
  await ask('Add a deload week to my plan', '给我的计划加一个减量周');
  await s.picture('08-plan', tall: 1300);
  await app.tap(find.byKey(const Key('proposal-no')));
  await app.tap(find.byKey(const Key('chat-new')));
  await ask('Make me a dark red palette', '给我一个深红色的配色');
  await s.picture('09-palette', tall: 1000);
  await app.tap(find.byKey(const Key('proposal-yes')));
  await s.picture('10-palette-on');
  await app.tap(find.byKey(const Key('chat-new')));
  await ask('Which muscles get too little work?', '哪些肌群练得太少？');
  await s.picture('14-muscles');
  await app.tap(find.byKey(const Key('chat-new')));
  await ask('I weighed 92.4 this morning', '今早体重 92.4');
  await s.picture('15-weigh-in');
  await app.tap(find.byKey(const Key('proposal-yes')));
  await app.tap(find.byKey(const Key('chats')));
  await s.picture('11-chats');
  await app.tap(find.byKey(const Key('open-changes')));
  await s.picture('12-changes');
  await tester.tap(find.byKey(const Key('header-back')).hitTestable().first);
  await app.settle();
  await app.tap(find.byKey(const Key('chat-new')));
  model.held = true;
  await ask('What should I expect in my next workout?', '下一次训练会是什么样？');
  await s.picture('13-busy');
  await app.tap(find.byKey(const Key('ask-stop')));
});
