/// A server in memory, for previews (`?account=`) and tests. It speaks as `backend/` does:
/// accounts, the list of events of each, and the uploaded routes. Nothing leaves the app.
library;

import 'dart:async';
import 'dart:convert';

import '../platform/transport.dart';

/// One account on it.
class DemoAccount {
  DemoAccount(this.id, this.email, this.password);

  final String id, email;
  String password;

  /// In the order in which they came; the number of an event is its place, from 1.
  final events = <Map<String, Object?>>[];
  final devices = <String, Map<String, Object?>>{};
  final routes = <Map<String, Object?>>[];

  /// The refresh tokens that count, with the device each was last used by.
  final sessions = <String, String?>{};
}

class DemoServer implements Transport {
  final accounts = <String, DemoAccount>{};

  /// Nobody answers.
  bool offline = false;

  /// Answers wait until this is done.
  Completer<void>? hold;

  /// Every answer is this one, as from a broken server.
  ServerAnswer? broken;

  /// The most events, and the most routes, in one answer.
  int page = 500;
  int routePage = 20;

  /// What was asked: method and path. Never what was in it.
  final asked = <String>[];

  /// Access tokens, with the refresh token of each.
  final _access = <String, String>{};
  int _tokens = 0;

  DemoAccount add(String email, String password) =>
      accounts[email] = DemoAccount('user-${accounts.length + 1}', email, password);

  /// The server forgets who is signed in, as after "sign out everywhere".
  void signEverybodyOut() {
    _access.clear();
    for (final account in accounts.values) {
      account.sessions.clear();
    }
  }

  /// Access tokens last a few minutes only.
  void letAccessEnd() => _access.clear();

  @override
  Future<ServerAnswer> send(
    String method,
    Uri url,
    Map<String, String> headers, [
    String? body,
  ]) async {
    asked.add('$method ${url.path}');
    if (offline) throw const Unreachable();
    if (hold case final hold?) await hold.future;
    if (broken case final broken?) return broken;
    final json = body == null || body.isEmpty ? const <String, Object?>{} : jsonDecode(body);
    return _answer(method, url, headers, json as Map<String, Object?>);
  }

  static ServerAnswer _say(int status, Object? json) => ServerAnswer(status, jsonEncode(json));
  static ServerAnswer _no(int status, String code) => _say(status, {'error': code, 'code': code});

  ServerAnswer _answer(
    String method,
    Uri url,
    Map<String, String> headers,
    Map<String, Object?> json,
  ) {
    switch (url.path) {
      case '/v1/auth/sign-up':
        final email = json['email']! as String, password = json['password']! as String;
        if (accounts.containsKey(email)) return _no(409, 'email_in_use');
        if (password.length < 10) return _no(400, 'invalid_password');
        return _signedIn(add(email, password), headers);
      case '/v1/auth/sign-in':
        final account = accounts[json['email']];
        if (account == null || account.password != json['password']) {
          return _no(401, 'invalid_credentials');
        }
        return _signedIn(account, headers);
      case '/v1/auth/refresh':
        final token = json['refreshToken'];
        for (final account in accounts.values) {
          // Without one it is a browser, whose cookie says who it is.
          final old = token ?? account.sessions.keys.lastOrNull;
          if (!account.sessions.containsKey(old)) continue;
          return _signedIn(account, headers, device: account.sessions.remove(old));
        }
        return _no(401, 'session_revoked');
    }
    final token = headers['Authorization']?.replaceFirst('Bearer ', '');
    final session = _access[token];
    final account = accounts.values
        .where((account) => account.sessions.containsKey(session))
        .firstOrNull;
    if (session == null || account == null) return _no(401, 'unauthorized');
    switch ((method, url.path)) {
      case ('POST', '/v1/auth/sign-out'):
        account.sessions.remove(session);
        return const ServerAnswer(204, '');
      case ('POST', '/v2/sync'):
        account.sessions[session] = (json['device']! as Map)['id']! as String;
        return sync(account, json);
      case ('POST', '/v2/account/devices/sign-out'):
        final device = json['device']! as String;
        if (account.devices.remove(device) == null) return _no(404, 'not_found');
        account.sessions.removeWhere((_, of) => of == device);
        return const ServerAnswer(204, '');
      case ('POST', '/v2/account/delete'):
        if (json['password'] != account.password) return _no(403, 'invalid_credentials');
        accounts.remove(account.email);
        return const ServerAnswer(204, '');
      case ('GET', '/v1/private-routes/'):
        final from = int.parse(url.queryParameters['after'] ?? '0');
        final upto = from + routePage;
        return _say(200, {
          'items': account.routes.skip(from).take(routePage).toList(),
          'nextCursor': upto < account.routes.length ? '$upto' : null,
        });
    }
    if (method == 'DELETE' && url.path.startsWith('/v1/private-routes/')) {
      final id = url.pathSegments[2];
      final before = account.routes.length;
      account.routes.removeWhere((route) => route['id'] == id);
      return account.routes.length < before ? const ServerAnswer(204, '') : _no(404, 'not_found');
    }
    return _no(404, 'not_found');
  }

  ServerAnswer _signedIn(DemoAccount account, Map<String, String> headers, {String? device}) {
    final access = 'access-${++_tokens}', refresh = 'refresh-$_tokens';
    account.sessions[refresh] = device;
    _access[access] = refresh;
    return _say(200, {
      'accessToken': access,
      // A browser gets it as a cookie.
      if (headers['X-Fittin-Auth-Platform'] != 'web') 'refreshToken': refresh,
      'user': {'id': account.id, 'email': account.email},
    });
  }

  /// What a device sends, and what is new for it.
  ServerAnswer sync(DemoAccount account, Map<String, Object?> push) {
    final after = (push['after']! as num).toInt();
    if (after > account.events.length) return _no(409, 'server_behind');
    final device = push['device']! as Map<String, Object?>;
    account.devices[device['id']! as String] = {
      ...device,
      'seen_at': DateTime.now().millisecondsSinceEpoch,
    };
    final known = {for (final event in account.events) event['id']};
    final sent = <Object?, String>{};
    for (final event in push['events']! as List<Object?>) {
      event as Map<String, Object?>;
      sent[event['id']] = jsonEncode(event);
      if (known.add(event['id'])) account.events.add(event);
    }
    final upto = after + page < account.events.length ? after + page : account.events.length;
    return _say(200, {
      'after': after,
      'events': [
        for (var i = after; i < upto; i++)
          if (sent[account.events[i]['id']] == jsonEncode(account.events[i]))
            {'seq': i + 1, 'id': account.events[i]['id']}
          else
            {'seq': i + 1, ...account.events[i]},
      ],
      'upto': upto,
      'more': upto < account.events.length,
      'devices': account.devices.values.toList(),
    });
  }
}
