/// The assistant on this device: which conversation is open and what goes on in it. It
/// carries the calls of the core to the service and the answers back; it decides nothing.
///
/// It lives as long as the app state, so an answer goes on while another tab is open, and
/// the AI tab and Me show the same connection.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../app/ids.dart';
import '../../app/look.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../platform/model_calls.dart';
import '../../platform/secrets.dart';
import 'agent_api.dart';

/// Under this name the key is kept.
const agentKey = 'agent-key';

class AgentController extends ChangeNotifier {
  AgentController._(this.app) : _data = app.dataVersion {
    app.addListener(_replaced);
  }

  static final _of = Expando<AgentController>();

  static AgentController of(AppState app) => _of[app] ??= AgentController._(app);

  final AppState app;
  Core get _core => app.core;

  int _data;

  /// A backup was restored or everything was deleted: nothing here is true any more.
  void _replaced() {
    if (app.dataVersion == _data) return;
    _data = app.dataVersion;
    _giveUp();
    view = null;
    startNew();
    unawaited(load());
  }

  AgentView? view;
  bool hasKey = false;

  /// The first view could not be read.
  Failure? failure;

  /// The conversation that is open. Null: a new one, which gets its id with its first
  /// question.
  String? chat;
  String title = '';
  List<ChatItem> items = const [];
  int? earlier;
  ChatPhase phase = const ChatPhaseIdle();

  /// A conversation is being read.
  bool opening = false;

  bool get connected => view?.setup != null && hasKey;

  bool get busy => switch (phase) {
    ChatPhaseConnecting() ||
    ChatPhaseThinking() ||
    ChatPhaseWriting() ||
    ChatPhaseReading() => true,
    _ => false,
  };

  /// The call that is out. Another one, or none, and the pieces of it are no longer read.
  _Carried? _carried;

  void _tell(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// Reads the connection, and at first the last conversation when it is from today.
  Future<void> load() async {
    final first = view == null;
    // A page calls this while it is built, when nothing may ask to be built again.
    await null;
    if (failure != null) _tell(() => failure = null);
    final loaded = await app.attempt(() async {
      try {
        final view = await _core.agent();
        // A key goes with its connection, also when that went with everything else.
        if (view.setup == null) await _forgetKey();
        return (view, await _readKey(), null);
      } on CoreFailed catch (error) {
        return (null, false, error.failure);
      }
    });
    if (loaded == null) return;
    final (read, key, failed) = loaded;
    _tell(() {
      failure = failed;
      view = read ?? view;
      hasKey = key;
    });
    final last = read?.lastChat;
    if (first && last != null && chat == null) await open(last, onlyIfNew: true);
  }

  Future<bool> _readKey() async {
    try {
      return (await secrets.read(agentKey))?.isNotEmpty ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> _forgetKey() async {
    try {
      await secrets.write(agentKey, null);
    } on Object {
      // The device does not open its safe now.
    }
  }

  /// How long a conversation is gone on with when the app is opened again.
  static const _fresh = Duration(hours: 6);

  Future<void> open(String id, {bool onlyIfNew = false}) async {
    if (!onlyIfNew) _tell(() => opening = true);
    final read = await app.attempt(() => _core.chat(id));
    if (read == null) return _tell(() => opening = false);
    final age = DateTime.now().millisecondsSinceEpoch - read.card.updatedAt;
    if (onlyIfNew && age > _fresh.inMilliseconds) return;
    _tell(() {
      opening = false;
      chat = id;
      title = read.card.title;
      items = read.items;
      earlier = read.earlier;
      phase = read.phase;
    });
  }

  Future<void> readEarlier() async {
    final (id, before) = (chat, earlier);
    if (id == null || before == null) return;
    final read = await app.attempt(() => _core.chat(id, before: before));
    if (read == null || chat != id || earlier != before) return;
    _tell(() {
      items = [...read.items, ...items];
      earlier = read.earlier;
    });
  }

  void startNew() => _tell(() {
    chat = null;
    title = '';
    items = const [];
    earlier = null;
    phase = const ChatPhaseIdle();
  });

  Future<void> delete(String id) async {
    if (_carried?.chat == id) _giveUp();
    final view = await app.attempt(() => _core.deleteChat(id));
    if (view == null) return;
    this.view = view;
    id == chat ? startNew() : notifyListeners();
  }

  Future<void> ask(String text) async {
    final id = newId();
    final to = chat ?? newId();
    final now = DateTime.now().millisecondsSinceEpoch.toDouble();
    final steered = busy && chat != null;
    // On screen at once; the core's answer takes its place.
    _tell(() {
      if (chat == null) title = text;
      chat = to;
      items = [...items, ChatItemQuestion(id: id, at: now, text: text, steered: steered)];
      if (!busy) phase = const ChatPhaseConnecting();
    });
    // A question in one conversation stops the one that is still answered elsewhere.
    if (_carried != null && _carried!.chat != to) _giveUp();
    await _take(() => _core.askAgent(chat: to, id: id, text: text));
  }

  Future<void> stop() async {
    final id = chat;
    if (id == null) return;
    _giveUp();
    await _take(() => _core.stopAgent(id));
  }

  Future<void> resume() async {
    final id = chat;
    if (id == null) return;
    _tell(() => phase = const ChatPhaseConnecting());
    await _take(() => _core.resumeAgent(id));
  }

  /// The lifter's answer to a proposal. A confirmed one changes the training data, so the
  /// other screens read theirs again.
  Future<void> decide(String proposal, {required bool confirm}) async {
    final turn = await _take(() => _core.decideProposal(proposal, confirm: confirm));
    if (turn == null) return;
    if (confirm) await _changed();
  }

  Future<AgentProposal?> undo(String proposal) async {
    final undone = await app.attempt(() => _core.undoProposal(proposal));
    if (undone == null) return null;
    _tell(() {
      items = [
        for (final item in items)
          item is ChatItemProposal && item.value.id == proposal
              ? ChatItemProposal(value: undone)
              : item,
      ];
    });
    await _changed();
    return undone;
  }

  Future<void> _changed() async {
    final view = await app.attempt(_core.agent);
    if (view != null) _tell(() => this.view = view);
    // It may have been a palette.
    if (await app.change(_core.settings)) app.design.adoptSettings(app.settings!);
    await app.refreshHome();
  }

  /// Shows what the core says, and carries the call it wants.
  Future<ChatTurn?> _take(Future<ChatTurn> Function() action) async {
    final turn = await app.attempt(action);
    if (turn == null) {
      // Refused or failed: what is stored says how far it came.
      final id = chat;
      if (id != null) await open(id);
      return null;
    }
    _show(turn);
    final call = turn.call;
    if (call != null) unawaited(_carry(call, turn.chat));
    return turn;
  }

  void _show(ChatTurn turn) {
    if (turn.chat != chat || turn.items.isEmpty) return;
    final first = _idOf(turn.items.first);
    final from = items.indexWhere((item) => _idOf(item) == first);
    final before = from < 0 ? items : items.sublist(0, from);
    // What did not change stays the same object, so it is not drawn again.
    final kept = {
      for (final item in from < 0 ? const <ChatItem>[] : items.sublist(from)) item: item,
    };
    _tell(() {
      items = [...before, for (final item in turn.items) kept[item] ?? item];
      phase = turn.phase;
    });
  }

  void _giveUp() {
    _carried?.stop();
    _carried = null;
  }

  Future<void> _carry(AgentCall first, String chat) async {
    final carried = _Carried(chat);
    _carried = carried;
    AgentCall? next = first;
    while (next != null) {
      final call = next;
      next = null;
      final end = await carried.run(call, (text) async {
        final turn = await _answer(RequestAgentPiece(call: call.id, text: text));
        if (turn is! ResponseChatTurn || _carried != carried) return false;
        _show(turn.value);
        return turn.value.phase is! ChatPhaseFailed;
      });
      if (end == null || _carried != carried) break;
      final turn = await _answer(RequestAgentEnded(call: call.id, end: end));
      if (turn is! ResponseChatTurn || _carried != carried) break;
      _show(turn.value);
      next = turn.value.call;
    }
    if (_carried == carried) _carried = null;
  }

  Future<Response?> _answer(Request request) => app.attempt(() => _core.ask(request));

  // ---- The connection ----

  /// Saves the connection and, when it is given, the key. Answers what is wrong with it.
  Future<List<AgentSetupProblem>?> save({
    required String baseUrl,
    required String model,
    required int contextTokens,
    String? key,
    bool remember = false,
  }) async {
    final saved = await app.attempt(
      () => _core.saveAgentSetup(baseUrl: baseUrl, model: model, contextTokens: contextTokens),
    );
    if (saved == null) return null;
    final (view, problems) = saved;
    if (view == null) return problems;
    final kept = key ?? (secrets.safe ? null : await secrets.read(agentKey));
    if (kept != null) await secrets.write(agentKey, kept, remember: remember);
    final hasKey = await _readKey();
    _tell(() {
      this.view = view;
      this.hasKey = hasKey;
    });
    return const [];
  }

  /// Whether a test is running.
  bool testing = false;

  Future<AgentTestResult?> test() async {
    if (testing) return null;
    _tell(() => testing = true);
    AgentTestResult? result;
    try {
      var state = await _answer(const RequestTestAgent());
      final carried = _Carried(null);
      while (state is ResponseAgentTest && state.value.call != null) {
        final call = state.value.call!;
        AgentTest? broken;
        final end = await carried.run(call, (text) async {
          final more = await _answer(RequestAgentPiece(call: call.id, text: text));
          if (more is ResponseAgentTest && more.value.result != null) broken = more.value;
          return broken == null;
        });
        state = broken != null
            ? ResponseAgentTest(value: broken!)
            : await _answer(RequestAgentEnded(call: call.id, end: end ?? const AgentEndDone()));
      }
      if (state is ResponseAgentTest) result = state.value.result;
      final view = await app.attempt(_core.agent);
      if (view != null) this.view = view;
    } finally {
      _tell(() => testing = false);
    }
    return result;
  }

  Future<void> disconnect() async {
    _giveUp();
    final view = await app.attempt(_core.clearAgentSetup);
    if (view == null) return;
    await _forgetKey();
    _tell(() {
      this.view = view;
      hasKey = false;
      if (busy) phase = const ChatPhaseIdle();
    });
  }

  // ---- What it remembers ----

  Future<bool> _views(Future<AgentView> Function() action) async {
    final view = await app.attempt(action);
    if (view == null) return false;
    _tell(() => this.view = view);
    return true;
  }

  Future<bool> setRemembers(bool on) => _views(() => _core.setAgentRemembers(on: on));

  Future<bool> savePreference(String? id, String text) =>
      _views(() => _core.saveAgentPreference(id ?? newId(), text));

  Future<bool> deletePreference(String? id) => _views(() => _core.deleteAgentPreference(id));
}

String _idOf(ChatItem item) => switch (item) {
  ChatItemQuestion(:final id) || ChatItemAnswer(:final id) || ChatItemShortened(:final id) => id,
  ChatItemRead(:final value) => value.id,
  ChatItemChart(:final value) => value.id,
  ChatItemProposal(:final value) => value.id,
  _ => '',
};

/// The name of an item on screen: the same for as long as it is there.
String chatItemId(ChatItem item) => _idOf(item);

/// Carries one call after another, and can be stopped.
class _Carried {
  _Carried(this.chat);

  final String? chat;
  StreamSubscription<String>? _pieces;
  Completer<AgentEnd?>? _over;

  void stop() {
    _pieces?.cancel();
    if (_over?.isCompleted == false) _over!.complete(null);
  }

  /// Sends [call]. Hands its pieces to [piece], one at a time and together with what came
  /// meanwhile, until it says no. Answers how the call ended, or null when it was stopped.
  Future<AgentEnd?> run(AgentCall call, Future<bool> Function(String text) piece) async {
    final over = _over = Completer<AgentEnd?>();
    if (call.waitMs > 0) {
      await Future.any([Future<void>.delayed(Duration(milliseconds: call.waitMs)), over.future]);
      if (over.isCompleted) return null;
    }
    String? key;
    try {
      key = await secrets.read(agentKey);
    } on Object {
      key = null;
    }
    if (over.isCompleted) return null;
    if (key == null || key.isEmpty) return const AgentEndNoKey();

    final waiting = StringBuffer();
    Future<void>? handing;
    Future<void> hand() async {
      while (waiting.isNotEmpty && !over.isCompleted) {
        final text = '$waiting';
        waiting.clear();
        if (!await piece(text)) return stop();
      }
    }

    void end(AgentEnd how) async {
      await handing;
      await hand();
      if (!over.isCompleted) over.complete(how);
    }

    _pieces = modelCalls
        .send(url: call.url, key: key, body: call.body)
        .listen(
          (text) {
            waiting.write(text);
            handing ??= hand().whenComplete(() => handing = null);
          },
          onError: (Object error) => end(switch (error) {
            CallRefused(:final status, :final body) => AgentEndRefused(status: status, body: body),
            CallTimedOut() => const AgentEndTimedOut(),
            _ => const AgentEndUnreachable(),
          }),
          onDone: () => end(const AgentEndDone()),
          cancelOnError: true,
        );
    return over.future;
  }
}
