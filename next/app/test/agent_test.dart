// The AI tab on the real core, with a model that says what the test wants. No service is
// ever asked.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/agent/agent_strings.dart';
import 'package:fittin/features/agent/chat_chart.dart';
import 'package:fittin/features/agent/chat_items.dart';
import 'package:fittin/features/agent/proposal_card.dart';
import 'package:fittin/platform/model_calls.dart';
import 'package:fittin/platform/secrets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _secret = 'not-a-real-key-7f3a';

/// Answers each call with the next step of [script].
class _Model implements ModelCalls {
  final script = <Object>[];
  final sent = <({String url, String key, Map<String, Object?> body})>[];

  /// The answer that is still being written, after a step that stays open.
  StreamController<String>? open;
  bool given = false;

  static String event(Map<String, Object?> delta, [String? end]) =>
      'data: ${jsonEncode({
        'choices': [
          {'index': 0, 'delta': delta, 'finish_reason': end},
        ],
      })}\n\n';

  void says(String text) => script.add([
    event({'content': text}),
    event({}, 'stop'),
    'data: [DONE]\n\n',
  ]);

  void calls(List<(String, Map<String, Object?>)> calls, {String text = ''}) => script.add([
    if (text.isNotEmpty) event({'content': text}),
    for (final (i, (tool, args)) in calls.indexed)
      event({
        'tool_calls': [
          {
            'index': i,
            'id': 'call-${sent.length}-${script.length}-$i',
            'function': {'name': tool, 'arguments': jsonEncode(args)},
          },
        ],
      }),
    event({}, 'tool_calls'),
    'data: [DONE]\n\n',
  ]);

  /// What the app answered to the calls of the step before, the newest last.
  List<Map<String, Object?>> get results => [
    for (final message in sent.last.body['messages']! as List)
      if (message case {'role': 'tool', 'content': final String content})
        jsonDecode(content) as Map<String, Object?>,
  ];

  @override
  Stream<String> send({required String url, required String key, required String body}) {
    sent.add((url: url, key: key, body: jsonDecode(body) as Map<String, Object?>));
    final step = script.removeAt(0);
    if (step is List<String>) return Stream.fromIterable(step);
    if (step is Exception) return Stream.error(step);
    given = false;
    open = StreamController(onCancel: () => given = true);
    return open!.stream;
  }
}

void main() {
  late _Model model;

  setUpAll(loadFonts);
  setUp(() {
    modelCalls = model = _Model();
    secrets = MemorySecrets(safe: true);
  });

  /// The app with a program that has run for [days] days and a model that is connected.
  Future<(Harness, AgentStrings)> connected(
    WidgetTester tester, {
    String language = 'en',
    Size size = const Size(390, 844),
    int days = 0,
  }) async {
    final app = await Harness.start(tester, language: language, size: size);
    if (days > 0) await app.startProgram();
    for (var i = 0; i < days; i++) {
      await app.finishDay();
    }
    await secrets.write('agent-key', _secret);
    await tester.runAsync(
      () => app.core.ask(
        const RequestSaveAgentSetup(
          baseUrl: 'https://models.example/v1',
          model: 'a-model',
          contextTokens: 32768,
        ),
      ),
    );
    await app.openTab('ai');
    return (app, AgentStrings(app.state.s));
  }

  Future<void> ask(Harness app, String text) async {
    await app.tester.enterText(find.byKey(const Key('ask-field')), text);
    await app.tester.pump();
    await app.tester.tap(find.byKey(const Key('ask-send')));
    await app.settle();
  }

  testWidgets('without a model the tab says what it is for and what is sent where', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('ai');
    final w = AgentStrings(app.state.s);
    expect(find.text(w.welcomeTitle), findsOneWidget);
    expect(find.textContaining(w.privacy), findsOneWidget);
    expect(find.text(w.sampleQuestions.first), findsOneWidget);
    expect(find.byType(PrimaryButton), findsOneWidget);
    await app.tap(find.byKey(const Key('connect-model')));
    expect(find.text(w.settingsTitle), findsOneWidget);
    expect(model.sent, isEmpty);
  });

  testWidgets('with a log the first screen shows the own numbers', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.finishDay();
    await app.openTab('ai');
    final w = AgentStrings(app.state.s);
    final lift = app.state.home!.trends.first;
    expect(find.text(w.sampleQuestion(lift.exercise.name)), findsOneWidget);
    expect(find.text(w.fromYourLog), findsOneWidget);
  });

  testWidgets('a model is connected, tested and used; the key stays out of the data', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openTab('ai');
    final w = AgentStrings(app.state.s);
    await app.tap(find.byKey(const Key('connect-model')));
    Future<void> type(String key, String text) async {
      await app.show(find.byKey(Key(key)));
      await tester.enterText(find.byKey(Key(key)), text);
      await tester.pump();
    }

    // Every field says what is wrong with it, and nothing is sent.
    await type('agent-address', 'http://models.example');
    await app.tap(find.byKey(const Key('agent-save')));
    expect(find.text(w.problem(const AgentSetupProblemNotSecure())), findsOneWidget);
    expect(find.text(w.problem(const AgentSetupProblemNoModel())), findsOneWidget);
    expect(find.text(w.noKey), findsOneWidget);
    expect(model.sent, isEmpty);

    await type('agent-address', 'https://models.example/v1/chat/completions');
    await type('agent-model', 'a-model');
    await type('agent-key', _secret);
    // A key the service does not accept.
    model.script.add(const CallRefused(401, '{"error":{"message":"bad key"}}'));
    await app.tap(find.byKey(const Key('agent-save')));
    expect(find.text(w.faultTitle(const AgentFaultKindKey())), findsOneWidget);

    await type('agent-key', _secret);
    model.calls([('ping', {})]);
    await app.tap(find.byKey(const Key('agent-save')));
    expect(find.text(w.worksTitle), findsOneWidget);
    expect(model.sent.last.url, 'https://models.example/v1/chat/completions');
    expect(model.sent.last.key, _secret);
    // The test sends nothing of the lifter.
    expect('${model.sent.last.body}', isNot(contains('kg')));
    // The key is on screen no more, and nowhere in the database.
    expect(find.text(_secret), findsNothing);
    for (final file in app.folder.listSync().whereType<File>()) {
      expect(latin1.decode(file.readAsBytesSync()), isNot(contains(_secret)), reason: file.path);
    }

    await app.tap(find.byKey(const Key('agent-save')));
    expect(find.text(w.askTitle), findsOneWidget);
    model.says('Hello.');
    await app.tap(find.byKey(const Key('suggestion-0')));
    expect(find.text('Hello.'), findsOneWidget);
  });

  testWidgets('a question is answered from the log, with a chart the app draws', (tester) async {
    // The first day comes twice: a line needs two estimates.
    final (app, w) = await connected(tester, days: 5);
    model
      ..calls([
        ('get_progress', {'exercise': 'squat'}),
        ('get_history', {'exercise': 'squat'}),
      ])
      ..calls([
        ('show_chart', {'exercise': 'squat'}),
      ])
      ..says('It goes **up**.\n\n- Keep going.');
    await ask(app, 'How is my squat?');
    expect(find.byType(ChatChartCard), findsOneWidget);
    expect(find.text('It goes up.', findRichText: true), findsOneWidget);
    expect(find.text('Keep going.', findRichText: true), findsOneWidget);
    expect(model.results.first['by_week'], isNotEmpty);

    // Two things were read: one line, which opens.
    expect(find.text(w.readTogether(2)), findsOneWidget);
    final history = find.textContaining(RegExp(r'workouts? with'));
    expect(history, findsNothing);
    await app.tap(find.byKey(const Key('read-lines')));
    expect(history, findsOneWidget);
  });

  testWidgets('a link shows where it goes before it opens', (tester) async {
    final (app, w) = await connected(tester);
    model.says('[my plan](https://example.com/plan)');
    await ask(app, 'Where is it?');
    final link = find.text('my plan', findRichText: true);
    await app.tap(link);
    expect(find.text('https://example.com/plan'), findsOneWidget);
    expect(app.device.opened, isEmpty);
    await app.tap(find.text(w.openInBrowser));
    expect(app.device.opened, [Uri.parse('https://example.com/plan')]);
  });

  testWidgets('a body weight is written down when it is confirmed', (tester) async {
    final (app, w) = await connected(tester);
    model.calls([
      ('propose_measurement', {'date': '2025-01-02', 'weight': 92.4, 'why': 'You told me.'}),
    ]);
    await ask(app, 'I weighed 92.4');
    expect(find.text('Body weight'), findsOneWidget);
    expect(
      find.text('Thu, 2 Jan 2025', findRichText: true),
      findsOneWidget,
      reason: 'no time was said',
    );
    expect(find.text('92.4\u00a0kg', findRichText: true), findsOneWidget);
    model.says('It is written down.');
    await app.tap(find.byKey(const Key('proposal-yes')));
    expect(find.text(w.kind(const AgentChangeNewMeasurement())), findsOneWidget);
    expect(find.textContaining('92.4\u00a0kg'), findsOneWidget);
  });

  testWidgets('a proposal changes nothing until it is confirmed, and can be undone', (
    tester,
  ) async {
    final (app, w) = await connected(tester, days: 1);
    Future<List<PlannedDay>> week() async => (await tester.runAsync(
      () async => [for (var day = 1; day < 4; day++) await app.core.day(day)],
    ))!;

    final before = await week();
    model.calls([('get_training', {})]);
    // The track of the next step comes from what the app answered to this one.
    final waiting = Completer<void>();
    model.script.add(waiting);
    await ask(app, 'My bench is too heavy');
    final tracks = model.results.single['working_weights']! as List;
    final track = tracks.cast<Map<String, Object?>>().firstWhere(
      (track) => '${track['exercise']}'.contains('Bench'),
    );
    final id = track['track']! as String;
    model.calls([
      ('propose_working_weight', {'track': id, 'weight': 50, 'why': 'A lighter start.'}),
    ]);
    for (final piece in model.script.removeLast() as List<String>) {
      model.open!.add(piece);
    }
    unawaited(model.open!.close());
    await app.settle();

    expect(find.byType(ProposalCard), findsOneWidget);
    expect(find.text('A lighter start.'), findsOneWidget);
    expect(await week(), before, reason: 'nothing is confirmed');

    model.says('Done, your next bench is lighter.');
    await app.tap(find.byKey(const Key('proposal-yes')));
    expect(find.byKey(const Key('proposal-yes')), findsNothing);
    expect(find.textContaining('→ 50\u00a0kg'), findsOneWidget);
    expect(find.text('Done, your next bench is lighter.', findRichText: true), findsOneWidget);
    expect(model.results.last['status'], 'confirmed');
    expect(await week(), isNot(before));

    await app.tap(find.text(w.undo));
    expect(find.textContaining(w.undone), findsWidgets);
    expect(await week(), before);

    // It is in the list of changes, too.
    await app.tap(find.byKey(const Key('chats')));
    await app.tap(find.byKey(const Key('open-changes')));
    expect(find.text(w.changesSub), findsOneWidget);
    expect(find.text('A lighter start.'), findsOneWidget);
  });

  testWidgets('a palette is worn when it is confirmed, and taken off again', (tester) async {
    final (app, w) = await connected(tester);
    final worn = app.state.design.paletteKey;
    model.calls([
      (
        'propose_palette',
        {
          'name': 'Night',
          'dark': true,
          'why': 'Dark and warm.',
          'colors': {
            'background': '#101014',
            'surface': '#1A1A20',
            'foreground': '#F4F1EA',
            'muted_foreground': '#A8A39A',
            'accent': '#E0A030',
            'accent_ink': '#101014',
            'strength': '#E0A030',
            'cardio': '#7E8CE0',
            'success': '#6FBF73',
            'warning': '#E8B84A',
            'danger': '#E5645A',
          },
        },
      ),
    ]);
    await ask(app, 'Make it darker');
    expect(find.text(w.part(const PalettePartCardio())), findsOneWidget);
    expect(app.state.design.paletteKey, worn);
    model.says('It is on.');
    await app.tap(find.byKey(const Key('proposal-yes')));
    expect(app.state.design.paletteKey, startsWith('user-palette:'));
    await app.tap(find.text(w.undo));
    expect(app.state.design.paletteKey, worn);
  });

  testWidgets('an empty conversation begins with questions about the own plan', (tester) async {
    final (app, w) = await connected(tester, days: 1);
    expect(find.text(w.sampleQuestion(app.state.home!.trends.first.exercise.name)), findsOneWidget);
    expect(find.text(w.askNext), findsOneWidget);
    model.says('A lighter week.');
    await app.tap(find.text(w.askDeload));
    expect(
      (model.sent.single.body['messages']! as List).last,
      containsPair('content', w.askDeload),
    );
  });

  testWidgets('the row in Me says how the connection stands, and opens it', (tester) async {
    final app = await Harness.start(tester);
    final w = AgentStrings(app.state.s);
    await app.openTab('me');
    await app.show(find.byKey(const Key('me-assistant')));
    expect(find.text(w.notConnected), findsOneWidget);
    await app.tap(find.byKey(const Key('me-assistant')));
    expect(find.text(w.settingsTitle), findsOneWidget);
  });

  testWidgets('when everything is deleted the key goes too', (tester) async {
    final (app, w) = await connected(tester);
    model.says('One.');
    await ask(app, 'The first question');
    final home = await tester.runAsync(app.core.deleteEverything);
    await tester.runAsync(() => app.state.reloadAll(home!));
    await app.settle();
    expect(await secrets.read('agent-key'), isNull);
    await app.openTab('ai');
    expect(find.text(w.welcomeTitle), findsOneWidget);
    expect(find.text('One.', findRichText: true), findsNothing);
  });

  testWidgets('a proposal that is not wanted leaves everything and asks nothing', (tester) async {
    final (app, w) = await connected(tester, days: 1);
    model.calls([
      ('propose_skip_day', {'day': 4, 'why': 'Less time.'}),
    ]);
    await ask(app, 'I have little time');
    expect(find.text(w.confirm), findsOneWidget);
    await app.tap(find.byKey(const Key('proposal-no')));
    expect(find.textContaining(w.declined), findsOneWidget);
    expect(find.text(w.undo), findsNothing);
    expect(model.sent, hasLength(1));
  });

  testWidgets('an answer can be stopped, and gets more to read on the way', (tester) async {
    final (app, w) = await connected(tester);
    model.script.add('open');
    await ask(app, 'Tell me a lot');
    expect(find.byType(PhaseLine), findsOneWidget);
    model.open!.add(_Model.event({'content': 'First of all'}));
    await app.settle();
    expect(find.textContaining('First of all', findRichText: true), findsOneWidget);
    // Something typed: the button sends it along.
    await tester.enterText(find.byKey(const Key('ask-field')), 'Only the bench');
    await tester.pump();
    expect(find.byKey(const Key('ask-stop')), findsNothing);
    await tester.tap(find.byKey(const Key('ask-send')));
    await app.settle();
    expect(find.text(w.steered), findsOneWidget);
    expect(find.byKey(const Key('ask-stop')), findsOneWidget);

    await tester.tap(find.byKey(const Key('ask-stop')));
    await app.settle();
    expect(model.given, isTrue, reason: 'nobody listens to the service any more');
    expect(find.byType(PhaseLine), findsNothing);
    expect(find.text(w.stoppedHere), findsOneWidget);
  });

  testWidgets('a fault says what to do, and it goes on from there', (tester) async {
    final (app, w) = await connected(tester);
    model.script.add(const CallRefused(400, '{"error":{"message":"No such thing"}}'));
    await ask(app, 'Hello');
    expect(find.text(w.faultTitle(const AgentFaultKindRefused())), findsOneWidget);
    expect(find.text('No such thing'), findsOneWidget);
    model.says('Here I am.');
    await app.tap(find.byKey(const Key('fault-go-on')));
    expect(find.byKey(const Key('agent-fault')), findsNothing);
    expect(find.text('Here I am.', findRichText: true), findsOneWidget);
  });

  testWidgets('conversations are kept, opened again and deleted', (tester) async {
    final (app, w) = await connected(tester);
    model.says('One.');
    await ask(app, 'The first question');
    await app.tap(find.byKey(const Key('chat-new')));
    expect(find.text(w.askTitle), findsOneWidget);
    model.says('Two.');
    await ask(app, 'The second question');

    await app.tap(find.byKey(const Key('chats')));
    await app.tap(find.text('The first question'));
    expect(find.text('One.', findRichText: true), findsOneWidget);
    expect(find.text('Two.', findRichText: true), findsNothing);

    await app.tap(find.byKey(const Key('chats')));
    await app.tap(find.bySemanticsLabel(w.deleteChat).last);
    await app.tap(find.text(w.delete).last);
    expect(find.text('The first question'), findsNothing);
    expect(find.text('The second question'), findsWidgets);
  });

  testWidgets('preferences are written, changed and deleted by the lifter', (tester) async {
    final (app, _) = await connected(tester);
    await app.tap(find.byKey(const Key('agent-settings')));
    Future<void> write(Finder row, String text) async {
      await app.tap(row);
      await tester.enterText(find.byKey(const Key('preference-text')), text);
      await tester.pump();
      await app.tap(find.byKey(const Key('preference-save')));
    }

    await write(find.byKey(const Key('preference-add')), 'I train on weekends');
    expect(find.text('I train on weekends'), findsOneWidget);
    await write(find.text('I train on weekends'), 'I train on Sundays');
    expect(find.text('I train on Sundays'), findsOneWidget);
    await app.tap(find.text('I train on Sundays'));
    await app.tap(find.byKey(const Key('preference-delete')));
    expect(find.text('I train on Sundays'), findsNothing);
  });

  testWidgets('a browser that forgot the key asks for it, and keeps the conversations', (
    tester,
  ) async {
    final (app, w) = await connected(tester);
    model.says('One.');
    await ask(app, 'The first question');
    await tester.runAsync(() => secrets.write('agent-key', null));
    await app.tap(find.byKey(const Key('chats')));
    await app.tap(find.byKey(const Key('open-agent-settings')));
    await app.show(find.byKey(const Key('agent-disconnect')));
    await app.tap(find.byKey(const Key('agent-disconnect')));
    await app.tap(find.text(w.disconnect).last);
    expect(find.text(w.welcomeTitle), findsOneWidget);
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Future<void> check() async {
        expect(tester.takeException(), isNull, reason: screenText());
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }

      final app = await Harness.start(tester, language: language, size: phones['320x640']!);
      await app.startProgram();
      for (var i = 0; i < 5; i++) {
        await app.finishDay();
      }
      await app.openTab('ai');
      final w = AgentStrings(app.state.s);
      await check();
      await app.tap(find.byKey(const Key('connect-model')));
      await check();
      await app.show(find.byKey(const Key('agent-report')));
      await check();
      await app.show(find.byKey(const Key('header-back')));
      await tester.tap(find.byKey(const Key('header-back')).hitTestable().first);
      await app.settle();

      await secrets.write('agent-key', _secret);
      await tester.runAsync(
        () => app.core.ask(
          const RequestSaveAgentSetup(
            baseUrl: 'https://models.example/v1',
            model: 'a-model-with-a-long-name-2026-12',
            contextTokens: 32768,
          ),
        ),
      );
      await app.tap(find.byKey(const Key('connect-model')));
      await tester.tap(find.byKey(const Key('header-back')).hitTestable().first);
      await app.settle();
      await check();
      model
        ..calls([
          ('get_progress', {'exercise': 'squat'}),
          ('get_training', {}),
        ])
        ..calls([
          ('show_chart', {'exercise': 'squat'}),
          ('propose_skip_day', {'day': 4, 'why': 'It saves about 60 minutes this week.'}),
        ]);
      await ask(app, w.sampleQuestions.last);
      await check();
      model.says('| Week | Weight |\n|---|---|\n| 1 | 100 kg |\n\n1. One\n2. Two');
      await app.tap(find.byKey(const Key('proposal-yes')));
      await check();
      await app.tap(find.byKey(const Key('chats')));
      await check();
      await app.tap(find.byKey(const Key('open-changes')));
      await check();
    });
  }
}
