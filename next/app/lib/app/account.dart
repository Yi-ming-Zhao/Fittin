/// The account of the lifter: signing in, and keeping this device and the account the same.
///
/// Training never waits for it. The core finds out what is new and takes in what comes; this
/// only carries it, in the background, and says how it went. Nothing here is an error over
/// another screen: no connection is the normal case in a gym.
///
/// What is a secret:
/// * The password goes to the server when signing in, and is not kept.
/// * The refresh token is in the Keychain or the Keystore ([Secrets]). In a browser there is
///   no such place, so the server keeps it in a cookie that no script can read.
/// * The access token is only in memory, and lasts a few minutes.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bridge/core.dart';
import '../platform/secrets.dart' as platform;
import '../platform/secrets.dart' show Secrets;
import '../platform/transport.dart';
import 'account_routes.dart';
import 'account_strings.dart';
import 'ids.dart';
import 'state.dart';

/// Where the server is. Empty in this version: there is none yet.
const _address = String.fromEnvironment('FITTIN_SERVER');

/// The server and the way to it. Tests and previews put their own in its place.
class AccountLink {
  AccountLink({Transport? transport, Secrets? secrets, this.address = _address})
    : transport = transport ?? openTransport(),
      store = secrets ?? platform.secrets;

  final Transport transport;
  final Secrets store;

  /// Without a choice of the lifter's own.
  final String address;
}

/// An address the app may talk to. A password goes there, so it is encrypted, unless it is
/// this very device.
Uri? serverAddress(String text) {
  final uri = Uri.tryParse(text.trim());
  if (uri == null || uri.host.isEmpty || uri.hasQuery || uri.hasFragment) return null;
  final here = uri.host == 'localhost' || uri.host == '127.0.0.1';
  if (uri.scheme != 'https' && !(uri.scheme == 'http' && here)) return null;
  return uri.path.endsWith('/') ? uri.replace(path: uri.path.replaceAll(RegExp(r'/+$'), '')) : uri;
}

/// Why something did not work.
enum AccountTrouble {
  /// Nobody answered.
  offline,

  /// The server has a problem, or something else answered (the Wi-Fi of a gym).
  server,

  /// The core could not make a backup of what is here before it opened the account. Nothing
  /// was changed.
  noBackup,

  /// This device was signed out somewhere else, or a year has passed.
  signedOut,

  // When signing in.
  wrongPassword,
  emailTaken,
  emailInvalid,
  passwordLength,
  tooOften,

  // About one cardio route.
  /// Another device sent or deleted it in the meantime.
  routeChanged,
  routeTooLong,

  /// The account has no room for it.
  routesFull,

  /// It is not whole, or not a route.
  damaged,
}

/// What went wrong, in the words of the lifter.
String accountTroubleText(Strings s, AccountTrouble trouble) => s.ac(switch (trouble) {
  AccountTrouble.offline => 'errOffline',
  AccountTrouble.server => 'errServer',
  AccountTrouble.noBackup => 'noBackupBody',
  AccountTrouble.signedOut => 'errOutNow',
  AccountTrouble.wrongPassword => 'errWrong',
  AccountTrouble.emailTaken => 'errTaken',
  AccountTrouble.emailInvalid => 'needEmail',
  AccountTrouble.passwordLength => 'needLonger',
  AccountTrouble.tooOften => 'errOften',
  AccountTrouble.routeChanged => 'errRouteChanged',
  AccountTrouble.routeTooLong => 'errRouteLong',
  AccountTrouble.routesFull => 'errRouteFull',
  AccountTrouble.damaged => 'errRouteDamaged',
});

class AccountFailed implements Exception {
  const AccountFailed(this.what);
  final AccountTrouble what;
}

/// A cardio route in the account.
@immutable
class CloudRoute {
  const CloudRoute({
    required this.id,
    required this.version,
    required this.name,
    required this.startedAt,
    required this.seconds,
    required this.kilometers,
    required this.complete,
  });

  /// What the server says about one, or null when it cannot be read.
  static CloudRoute? read(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], version = json['version'];
    if (id is! String || version is! num) return null;
    final started = json['startedAt'], active = json['activeMilliseconds'];
    final meters = json['distanceMeters'], name = json['activityName'];
    final at = started is String ? DateTime.tryParse(started) : null;
    return CloudRoute(
      id: id,
      version: version.toInt(),
      name: name is String ? name : '',
      startedAt: at?.millisecondsSinceEpoch.toDouble(),
      seconds: active is num ? active ~/ 1000 : null,
      kilometers: meters is num ? meters / 1000 : null,
      complete: json['incomplete'] != true,
    );
  }

  final String id;
  final int version;
  final String name;
  final double? startedAt;
  final int? seconds;
  final double? kilometers;

  /// An upload that stopped half way is not, and can only be deleted.
  final bool complete;
}

class AccountController extends ChangeNotifier {
  AccountController(this._app, {AccountLink? link}) : _link = link ?? AccountLink();

  final AppState _app;
  final AccountLink _link;

  /// One route at a time, to the account and back.
  late final oneRoute = AccountRoutes(this, () => _app.core, _send);

  static const _signedIn = 'account';
  static const _ownAddress = 'server';
  static const _refresh = 'account.refresh';

  /// After something was done, so that a few changes go together.
  static const _soon = Duration(seconds: 3);

  /// After it did not work, twice as long each time.
  static const _later = Duration(seconds: 30);
  static const _latest = Duration(minutes: 30);

  String? _access;

  /// What the core says about the account; null before it was asked.
  AccountView? view;

  bool _syncing = false;
  bool _again = false;
  bool _opened = false;
  bool _closed = false;
  int _failures = 0;
  DateTime? _lastSync;
  Timer? _timer;

  bool get syncing => _syncing;

  /// What went wrong with the last sync; null when it went well.
  AccountTrouble? trouble;

  /// The data on this device is of somebody else, and the lifter has to say what they want.
  OtherAccount? other;

  /// The lifter's own server, or the one of this version. Null: there is none.
  Uri? get server => serverAddress(ownAddress ?? _link.address);

  /// What the lifter typed; null for the one of this version.
  String? get ownAddress => switch (_app.device.prefs[_ownAddress]) {
    final String own when own.isNotEmpty => own,
    _ => null,
  };

  /// Who is signed in, or null.
  AccountOwner? get user {
    if (_app.device.prefs[_signedIn] case {'id': final String id, 'email': final String email}) {
      return AccountOwner(id: id, email: email);
    }
    return null;
  }

  @override
  void dispose() {
    close();
    super.dispose();
  }

  /// Stops what runs on its own.
  void close() {
    _closed = true;
    _timer?.cancel();
  }

  void _say() {
    if (!_closed) notifyListeners();
  }

  // ---- When to sync ----

  /// The app was started or is in front again: perhaps another device was used. Nobody
  /// waits for this.
  Future<void> look() async {
    final last = _lastSync;
    if (last != null && DateTime.now().difference(last) < _soon) return;
    await sync();
  }

  /// The core was asked something. What it changed goes to the account a moment later, so
  /// also the sets of a workout that goes on.
  void asked(Request request) {
    if (user == null || server == null || _closed || _syncing || _failures > 0) return;
    if (_own.contains(request.runtimeType)) return;
    _timer?.cancel();
    _timer = Timer(_soon, _sendWhatIsNew);
  }

  static const _own = {
    RequestAccount,
    RequestOpenAccount,
    RequestSwitchAccount,
    RequestLeaveAccount,
    RequestSyncCall,
    RequestSyncAnswer,
    RequestConflicts,
  };

  Future<void> _sendWhatIsNew() async {
    await read();
    if ((view?.waitingWorkouts ?? 0) + (view?.waitingChanges ?? 0) > 0) await sync();
  }

  /// Reads how the account is, without asking the server.
  Future<void> read() async {
    final read = await _app.attempt(_app.core.account);
    if (read == null) return;
    view = read;
    _say();
  }

  /// Another copy of the data took the place of this one.
  Future<void> replaced() async {
    _opened = false;
    other = null;
    await sync();
  }

  /// Sends and reads until both are the same. Never twice at once: asked while it goes on,
  /// it goes once more after that.
  Future<void> sync() async {
    if (_closed || user == null || server == null) return;
    if (_syncing) {
      _again = true;
      return;
    }
    _timer?.cancel();
    _syncing = true;
    _say();
    var changed = false;
    try {
      do {
        _again = false;
        await _open();
        while (true) {
          final call = await _app.core.syncCall();
          final answer = await _send('POST', call.path, call.body);
          final step = await _app.core.syncAnswer(answer.status, answer.body);
          changed = changed || step.changed;
          if (!step.more || _closed) break;
        }
      } while (_again && !_closed);
      trouble = null;
      _failures = 0;
      _lastSync = DateTime.now();
    } on DataOfAnother catch (error) {
      other = error.other;
    } on AccountFailed catch (error) {
      trouble = error.what;
      _tryLater();
    } on CoreFailed catch (error) {
      // Not an answer of our server, so it is as if there were none.
      debugPrint('sync: ${error.failure}');
      trouble = AccountTrouble.server;
      _tryLater();
    } on CoreUnavailable {
      // The app says so itself with the next thing it asks.
    }
    _syncing = false;
    if (_closed) return;
    if (other == null) await read();
    if (changed) await _app.refreshAll();
    _say();
  }

  void _tryLater() {
    if (_closed || trouble == AccountTrouble.signedOut) return;
    final wait = _later * (1 << (_failures > 6 ? 6 : _failures));
    _failures++;
    _timer = Timer(wait > _latest ? _latest : wait, sync);
  }

  Future<void> _open() async {
    if (_opened) return;
    try {
      await _app.core.openAccount(user!, device: newId(), deviceName: _deviceName);
    } on CoreFailed catch (error) {
      if (error.failure is! FailureStorage) rethrow;
      debugPrint('sync: ${error.failure}');
      throw const AccountFailed(AccountTrouble.noBackup);
    }
    _opened = true;
    other = null;
    // What was here may have belonged to nobody, and this account's own came back.
    await _app.refreshAll();
  }

  String get _deviceName => _app.s.ac(switch (_app.device.system) {
    'android' => 'deviceAndroid',
    'ios' => 'deviceIphone',
    'web' => 'deviceBrowser',
    _ => 'deviceComputer',
  });

  // ---- Signing in and out ----

  /// Null when it worked, or what went wrong. The password is not kept.
  Future<AccountTrouble?> signIn(String email, String password, {required bool create}) async {
    try {
      final answer = await _ask(
        'POST',
        create ? '/v1/auth/sign-up' : '/v1/auth/sign-in',
        jsonEncode({'email': email.trim(), 'password': password}),
      );
      if (answer.status >= 300) return said(answer);
      if (!await _keep(answer)) return AccountTrouble.server;
    } on AccountFailed catch (error) {
      return error.what;
    }
    _opened = false;
    trouble = null;
    _say();
    unawaited(sync());
    return null;
  }

  /// Null when it is not JSON, as from the Wi-Fi of a gym that wants a sign-in.
  static Object? json(ServerAnswer answer) {
    try {
      return jsonDecode(answer.body);
    } on FormatException {
      return null;
    }
  }

  static String? _code(ServerAnswer answer) => switch (json(answer)) {
    {'code': final String code} => code,
    _ => null,
  };

  static AccountTrouble said(ServerAnswer answer) => switch (_code(answer)) {
    'invalid_credentials' => AccountTrouble.wrongPassword,
    'email_in_use' => AccountTrouble.emailTaken,
    'invalid_email' => AccountTrouble.emailInvalid,
    'invalid_password' => AccountTrouble.passwordLength,
    'rate_limited' => AccountTrouble.tooOften,
    'route_conflict' || 'route_chunk_missing' => AccountTrouble.routeChanged,
    'route_storage_limit' || 'route_chunk_limit' => AccountTrouble.routesFull,
    _ => AccountTrouble.server,
  };

  /// Takes the tokens and the lifter from an answer. False when they are not in it.
  Future<bool> _keep(ServerAnswer answer) async {
    final said = json(answer);
    if (said case {
      'accessToken': final String access,
      'user': {'id': final String id, 'email': final String email},
    }) {
      _access = access;
      final refresh = said['refreshToken'];
      if (refresh is String) await _link.store.write(_refresh, refresh);
      _app.device.prefs[_signedIn] = {'id': id, 'email': email};
      _app.device.savePrefs();
      return true;
    }
    return false;
  }

  /// Signs this device out. What is on it stays, and still belongs to the account.
  Future<void> signOut() async {
    // Without a connection the server learns nothing; the tokens here are gone all the same.
    if (_access != null || !_app.device.isWeb) {
      await _send('POST', '/v1/auth/sign-out').then((_) {}, onError: (_) {});
    }
    await _forget();
    await read();
  }

  Future<void> _forget() async {
    _timer?.cancel();
    _access = null;
    _opened = false;
    other = null;
    trouble = null;
    oneRoute.forget();
    _app.device.prefs.remove(_signedIn);
    _app.device.savePrefs();
    await _link.store.write(_refresh, null);
    _say();
  }

  /// Signs another device out. It keeps its data. Null when it worked.
  Future<AccountTrouble?> signOutDevice(String id) async {
    final trouble = await _do('/v2/account/devices/sign-out', {'device': id});
    if (trouble == null) await sync();
    return trouble;
  }

  /// Deletes the account and everything in it from the server. What is on this device
  /// stays. Null when it worked.
  Future<AccountTrouble?> deleteAccount(String password) async {
    final trouble = await _do('/v2/account/delete', {'password': password});
    if (trouble != null) return trouble;
    await _forget();
    final left = await _app.attempt(_app.core.leaveAccount);
    if (left != null) view = left;
    _say();
    return null;
  }

  Future<AccountTrouble?> _do(String path, Map<String, Object?> body) async {
    try {
      final answer = await _send('POST', path, jsonEncode(body));
      return answer.status < 300 ? null : said(answer);
    } on AccountFailed catch (error) {
      return error.what;
    }
  }

  /// The data here is of somebody else: puts it aside and goes on with the account that
  /// signed in.
  Future<void> switchHere() async {
    final user = this.user;
    if (user == null) return;
    final read = await _app.attempt(
      () => _app.core.switchAccount(user, device: newId(), deviceName: _deviceName),
      retry: switchHere,
    );
    if (read == null) return;
    view = read;
    other = null;
    _opened = true;
    _say();
    final home = await _app.attempt(_app.core.home);
    if (home != null) await _app.reloadAll(home);
  }

  /// The lifter's own server; empty goes back to that of this version. False when it is not
  /// an address the app may talk to.
  bool setAddress(String text) {
    final address = text.trim();
    if (address.isNotEmpty && serverAddress(address) == null) return false;
    if (address.isEmpty) {
      _app.device.prefs.remove(_ownAddress);
    } else {
      _app.device.prefs[_ownAddress] = address;
    }
    _app.device.savePrefs();
    _say();
    return true;
  }

  // ---- Conflicts ----

  Future<List<Conflict>?> settle(Conflict conflict, String keep, {bool both = false}) async {
    final id = newId();
    final left = await _app.attempt(
      () => _app.core.settle(conflict.id, keep, both: both, newId: id),
    );
    if (left == null) return null;
    await read();
    await _app.refreshAll();
    return left;
  }

  // ---- Cloud routes ----

  /// A page of the routes in the account, the newest first, and where the next one starts;
  /// null after the last.
  Future<(List<CloudRoute>, String?)> routes({String? after}) async {
    final query = after == null ? '' : '?after=${Uri.encodeQueryComponent(after)}';
    final answer = await _send('GET', '/v1/private-routes/$query');
    final page = answer.status == 200 ? json(answer) : null;
    if (page is! Map) throw const AccountFailed(AccountTrouble.server);
    final items = page['items'], next = page['nextCursor'];
    if (items is! List) throw const AccountFailed(AccountTrouble.server);
    return (
      [for (final item in items) ?CloudRoute.read(item)],
      next is String && next.isNotEmpty ? next : null,
    );
  }

  /// Deletes a route from the account. On the devices it stays.
  Future<AccountTrouble?> deleteRoute(CloudRoute route) async {
    try {
      final id = Uri.encodeComponent(route.id);
      final answer = await _send(
        'DELETE',
        '/v1/private-routes/$id/manifest?version=${route.version}',
      );
      // Deleted from another device: that is what was wanted.
      final gone = answer.status < 300 || answer.status == 404;
      return gone ? null : AccountTrouble.server;
    } on AccountFailed catch (error) {
      return error.what;
    }
  }

  // ---- Talking to the server ----

  /// Without a token, for signing in.
  Future<ServerAnswer> _ask(String method, String path, [String? body]) async {
    final server = this.server;
    if (server == null) throw const AccountFailed(AccountTrouble.offline);
    try {
      return await _link.transport.send(method, Uri.parse('$server$path'), {
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        'X-Fittin-Auth-Version': '2',
        'X-Fittin-Auth-Platform': _app.device.isWeb ? 'web' : 'native',
        if (_access != null) 'Authorization': 'Bearer $_access',
      }, body);
    } on Unreachable {
      throw const AccountFailed(AccountTrouble.offline);
    }
  }

  /// As the account. A new access token is asked for when there is none or it is too old.
  Future<ServerAnswer> _send(String method, String path, [String? body]) async {
    if (user == null) throw const AccountFailed(AccountTrouble.signedOut);
    if (_access == null) await _renew();
    final answer = await _ask(method, path, body);
    if (answer.status != 401 || _code(answer) == 'invalid_credentials') return answer;
    await _renew();
    return _ask(method, path, body);
  }

  Future<void>? _renewing;

  /// The server takes a refresh token once, so two requests wait for the same answer.
  Future<void> _renew() => _renewing ??= _renewNow().whenComplete(() => _renewing = null);

  Future<void> _renewNow() async {
    _access = null;
    final web = _app.device.isWeb;
    final token = web ? null : await _link.store.read(_refresh);
    if (!web && token == null) throw const AccountFailed(AccountTrouble.signedOut);
    final answer = await _ask(
      'POST',
      '/v1/auth/refresh',
      web ? '{}' : jsonEncode({'refreshToken': token}),
    );
    if (answer.status == 401) throw const AccountFailed(AccountTrouble.signedOut);
    if (answer.status >= 300 || !await _keep(answer)) {
      throw const AccountFailed(AccountTrouble.server);
    }
  }
}
