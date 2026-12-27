/// What only the assistant asks the core.
library;

import '../../bridge/core.dart';

extension AgentCore on Core {
  Future<T> _of<T extends Response>(Request request) async => (await ask(request)) as T;

  static int get _offset => DateTime.now().timeZoneOffset.inMinutes;

  Future<AgentView> agent() async => (await _of<ResponseAgent>(const RequestAgent())).value;

  /// The new view, or what is wrong with what was typed.
  Future<(AgentView?, List<AgentSetupProblem>)> saveAgentSetup({
    required String baseUrl,
    required String model,
    required int contextTokens,
  }) async => switch (await ask(
    RequestSaveAgentSetup(baseUrl: baseUrl, model: model, contextTokens: contextTokens),
  )) {
    ResponseAgentSetupProblems(:final value) => (null, value),
    final response => ((response as ResponseAgent).value, const <AgentSetupProblem>[]),
  };

  Future<AgentView> clearAgentSetup() async =>
      (await _of<ResponseAgent>(const RequestClearAgentSetup())).value;

  Future<List<ChatCard>> chats({double? before, int limit = 30}) async =>
      (await _of<ResponseChats>(RequestChats(before: before, limit: limit))).value;

  Future<ChatView> chat(String id, {int? before}) async =>
      (await _of<ResponseChat>(RequestChat(id: id, before: before))).value;

  Future<AgentView> deleteChat(String id) async =>
      (await _of<ResponseAgent>(RequestDeleteChat(id: id))).value;

  Future<ChatTurn> askAgent({
    required String chat,
    required String id,
    required String text,
  }) async => (await _of<ResponseChatTurn>(
    RequestAskAgent(chat: chat, id: id, text: text, offsetMinutes: _offset),
  )).value;

  Future<ChatTurn> stopAgent(String chat) async =>
      (await _of<ResponseChatTurn>(RequestStopAgent(chat: chat))).value;

  Future<ChatTurn> resumeAgent(String chat) async =>
      (await _of<ResponseChatTurn>(RequestResumeAgent(chat: chat, offsetMinutes: _offset))).value;

  Future<ChatTurn> decideProposal(String id, {required bool confirm}) async =>
      (await _of<ResponseChatTurn>(
        RequestDecideProposal(id: id, confirm: confirm, offsetMinutes: _offset),
      )).value;

  Future<AgentProposal> undoProposal(String id) async =>
      (await _of<ResponseAgentProposal>(RequestUndoProposal(id: id))).value;

  Future<List<AgentProposal>> agentChanges() async =>
      (await _of<ResponseAgentChanges>(const RequestAgentChanges())).value;

  Future<AgentView> setAgentRemembers({required bool on}) async =>
      (await _of<ResponseAgent>(RequestSetAgentRemembers(on: on))).value;

  Future<AgentView> saveAgentPreference(String id, String text) async =>
      (await _of<ResponseAgent>(RequestSaveAgentPreference(id: id, text: text))).value;

  /// One, or with null all.
  Future<AgentView> deleteAgentPreference(String? id) async =>
      (await _of<ResponseAgent>(RequestDeleteAgentPreference(id: id))).value;

  Future<String> agentDiagnostics() async =>
      (await _of<ResponseText>(const RequestAgentDiagnostics())).value;
}
