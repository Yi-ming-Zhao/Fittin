/// What the account asks the core: whose data this is, what to send, what came back, and
/// what two devices changed without knowing of each other.
library;

import 'core.dart';

/// The data on this device is somebody else's. Nothing was changed.
class DataOfAnother implements Exception {
  const DataOfAnother(this.other);
  final OtherAccount other;
}

extension CoreSync on Core {
  Future<T> _as<T extends Response>(Request request) async {
    final response = await ask(request);
    if (response is T) return response;
    throw StateError('${request.runtimeType} was answered with ${response.runtimeType}');
  }

  Future<AccountView> account() async => (await _as<ResponseAccount>(const RequestAccount())).value;

  /// Throws [DataOfAnother]. [device] is a new id, used when this data has none.
  Future<AccountView> openAccount(
    AccountOwner account, {
    required String device,
    required String deviceName,
  }) async {
    final response = await ask(
      RequestOpenAccount(account: account, device: device, deviceName: deviceName),
    );
    if (response is ResponseOtherAccount) throw DataOfAnother(response.value);
    return (response as ResponseAccount).value;
  }

  /// Puts the data of whoever was here before aside.
  Future<AccountView> switchAccount(
    AccountOwner account, {
    required String device,
    required String deviceName,
  }) async => (await _as<ResponseAccount>(
    RequestSwitchAccount(account: account, device: device, deviceName: deviceName),
  )).value;

  Future<AccountView> leaveAccount() async =>
      (await _as<ResponseAccount>(const RequestLeaveAccount())).value;

  Future<ServerCall> syncCall() async =>
      (await _as<ResponseServerCall>(const RequestSyncCall())).value;

  Future<Synced> syncAnswer(int status, String body) async =>
      (await _as<ResponseSynced>(RequestSyncAnswer(status: status, body: body))).value;

  Future<List<Conflict>> conflicts() async =>
      (await _as<ResponseConflicts>(const RequestConflicts())).value;

  /// Keeps the version [keep] of a conflict, or with [both] that one too. Gives what is left.
  Future<List<Conflict>> settle(
    String conflict,
    String keep, {
    bool both = false,
    required String newId,
  }) async => (await _as<ResponseConflicts>(
    RequestSettle(conflict: conflict, keep: keep, both: both, newId: newId),
  )).value;

  // ---- Routes in the account ----

  /// What each route on this device is called in the account.
  Future<List<RouteHere>> routesHere() async =>
      (await _as<ResponseRoutesHere>(const RequestRoutesHere())).value;

  /// The route of a record in the form of the account; null when it is too long for it.
  Future<RouteToSend?> routeToSend(String record) async =>
      (await _as<ResponseRouteToSend>(RequestRouteToSend(record: record))).value;

  Future<TakenRoute> takeRoute(String id, String manifest, List<String> parts) async =>
      (await _as<ResponseRouteTaken>(RequestTakeRoute(id: id, manifest: manifest, parts: parts)))
          .value;
}
