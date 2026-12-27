/// One cardio route, to the account and back. Nothing here happens on its own: a route goes
/// up only after the lifter tapped for that one, and comes down only when they ask for it.
///
/// The core makes the parts and checks what comes back; this carries them one after the
/// other, so that it can say how far it is and stop between two.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bridge/core.dart';
import '../platform/transport.dart';
import 'account.dart';

enum RouteStep {
  /// Asking the account whether it has the route.
  looking,

  /// Only on this device.
  away,
  sending,

  /// All parts are there. What says so is on its way, and cannot be called back.
  finishing,

  /// Stopped by the lifter: what went up already is taken back.
  stopping,
  there,
  removing,
}

/// How a route of this device is in the account.
@immutable
class RouteState {
  const RouteState(this.step, {this.share = 0, this.trouble, this.half = false});

  final RouteStep step;

  /// Of the parts, from 0 to 1.
  final double share;

  /// Why the last thing did not work.
  final AccountTrouble? trouble;

  /// Parts of it are in the account, and it is not whole.
  final bool half;
}

class _Stopped implements Exception {
  const _Stopped();
}

/// A route on its way, of one account.
class _Way {
  _Way(this.user);
  final String user;
  bool stopped = false;
}

class AccountRoutes extends ChangeNotifier {
  AccountRoutes(this._account, this._core, this._send);

  final AccountController _account;
  final Core Function() _core;
  final Future<ServerAnswer> Function(String method, String path, [String? body]) _send;

  final _states = <String, RouteState>{};
  final _ways = <String, _Way>{};

  /// The most in one message to the core.
  static const _mostBytes = 15 * 1024 * 1024;
  static const _mostParts = 256;
  static final _hash = RegExp(r'^[a-f0-9]{64}$');

  /// Of the route of a record; null before anybody asked.
  RouteState? of(String record) => _states[record];

  void _say(String record, _Way way, RouteState state) {
    if (_ways[record] != way) return;
    _states[record] = state;
    notifyListeners();
  }

  /// Somebody signed out: nothing goes on, and what was known is of another account.
  void forget() {
    for (final way in _ways.values) {
      way.stopped = true;
    }
    _ways.clear();
    _states.clear();
    notifyListeners();
  }

  /// Runs [action] unless something goes on with this route already.
  Future<void> _go(
    String record,
    RouteState start,
    Future<RouteState> Function(_Way way) action,
    RouteState Function(AccountTrouble trouble) failed,
  ) async {
    final user = _account.user;
    if (user == null || _ways.containsKey(record)) return;
    final way = _ways[record] = _Way(user.id);
    _say(record, way, start);
    RouteState end;
    try {
      end = await action(way);
    } on AccountFailed catch (error) {
      end = failed(error.what);
    } on CoreFailed catch (error) {
      debugPrint('route: ${error.failure}');
      end = failed(AccountTrouble.damaged);
    } on CoreUnavailable {
      end = failed(AccountTrouble.damaged);
    }
    _say(record, way, end);
    if (_ways[record] == way) _ways.remove(record);
  }

  /// Asks for the way only while it is the same account.
  Future<ServerAnswer> _ask(_Way way, String method, String path, [String? body]) {
    if (_account.user?.id != way.user) throw const AccountFailed(AccountTrouble.signedOut);
    return _send(method, path, body);
  }

  /// Like [_ask], for what changes something. The server takes sixty of these a minute, and
  /// a long day has more parts, so this waits for the next minute. With [stoppable] the
  /// lifter can end the wait.
  Future<ServerAnswer> _change(
    _Way way,
    String method,
    String path, {
    String? body,
    bool stoppable = false,
  }) async {
    for (var wait = 0; ; wait++) {
      final answer = await _ask(way, method, path, body);
      if (answer.status < 300) return answer;
      final failed = _failed(answer);
      if (failed.what != AccountTrouble.tooOften || wait == 3) throw failed;
      for (var second = 0; second < 61; second++) {
        if (stoppable && way.stopped) throw const _Stopped();
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
  }

  static String _path(String id, String what) =>
      '/v1/private-routes/${Uri.encodeComponent(id)}/$what';

  static AccountFailed _failed(ServerAnswer answer) =>
      AccountFailed(AccountController.said(answer));

  /// What the account says about a route: its version, and whether it is there. A deleted
  /// one still has a version, which the next one follows.
  Future<(int, bool)> _version(_Way way, String id) async {
    final answer = await _ask(way, 'GET', _path(id, 'manifest'));
    if (answer.status == 404) return (0, false);
    if (answer.status != 200) throw _failed(answer);
    final json = AccountController.json(answer);
    if (json case {'version': final int version}) return (version, json['deleted'] != true);
    throw const AccountFailed(AccountTrouble.server);
  }

  Future<String> _id(String record) async {
    for (final route in await _core().routesHere()) {
      if (route.record == record) return route.id;
    }
    throw const AccountFailed(AccountTrouble.damaged);
  }

  /// Asks whether the route of a record is in the account. Only its name is sent.
  Future<void> look(String record) =>
      _go(record, _states[record] ?? const RouteState(RouteStep.looking), (way) async {
        final (_, there) = await _version(way, await _id(record));
        return RouteState(there ? RouteStep.there : RouteStep.away);
      }, (trouble) => RouteState(RouteStep.looking, trouble: trouble));

  /// Sends the route of a record to the account.
  Future<void> keep(String record) async {
    var sent = false;
    await _go(record, const RouteState(RouteStep.sending), (way) async {
      final route = await _core().routeToSend(record);
      if (route == null) throw const AccountFailed(AccountTrouble.routeTooLong);
      final (version, there) = await _version(way, route.id);
      if (there) return const RouteState(RouteStep.there);
      try {
        for (final (i, part) in route.parts.indexed) {
          if (way.stopped) throw const _Stopped();
          sent = true;
          await _change(
            way,
            'PUT',
            _path(route.id, 'chunks/${part.hash}'),
            body: part.body,
            stoppable: true,
          );
          if (!way.stopped) {
            final share = (i + 1) / (route.parts.length + 1);
            _say(record, way, RouteState(RouteStep.sending, share: share));
          }
        }
        if (way.stopped) throw const _Stopped();
      } on _Stopped {
        if (sent) await _delete(way, route.id, version);
        return const RouteState(RouteStep.away);
      }
      _say(record, way, const RouteState(RouteStep.finishing, share: 1));
      await _change(
        way,
        'PUT',
        _path(route.id, 'manifest'),
        body: jsonEncode({
          'expectedVersion': version,
          'session': jsonDecode(route.session),
          'chunks': [for (final part in route.parts) part.hash],
        }),
      );
      return const RouteState(RouteStep.there);
    }, (trouble) => RouteState(RouteStep.away, trouble: trouble, half: sent));
  }

  /// Stops sending, and takes back what is in the account already.
  void stop(String record) {
    final way = _ways[record];
    if (way == null || _states[record]?.step != RouteStep.sending) return;
    way.stopped = true;
    _say(record, way, const RouteState(RouteStep.stopping));
  }

  Future<void> _delete(_Way way, String id, int version) =>
      _change(way, 'DELETE', _path(id, 'manifest?version=$version'));

  /// Deletes the route of a record from the account. On this device it stays.
  Future<void> remove(String record) =>
      _go(record, const RouteState(RouteStep.removing), (way) async {
        final id = await _id(record);
        final (version, there) = await _version(way, id);
        if (there) await _delete(way, id, version);
        return const RouteState(RouteStep.away);
      }, (trouble) => RouteState(RouteStep.there, trouble: trouble));

  /// Brings a route of the account to this device. Null when [stopped] said so; throws
  /// [AccountFailed].
  Future<TakenRoute?> take(
    CloudRoute route, {
    required void Function(double share) onShare,
    required bool Function() stopped,
  }) async {
    final user = _account.user;
    if (user == null) throw const AccountFailed(AccountTrouble.signedOut);
    final way = _Way(user.id);
    final manifest = await _ask(way, 'GET', _path(route.id, 'manifest'));
    if (manifest.status == 404) throw const AccountFailed(AccountTrouble.routeChanged);
    if (manifest.status != 200) throw _failed(manifest);
    final json = AccountController.json(manifest);
    if (json is! Map) throw const AccountFailed(AccountTrouble.server);
    if (json['deleted'] == true) throw const AccountFailed(AccountTrouble.routeChanged);
    final hashes = json['chunks'];
    if (hashes is! List ||
        hashes.length > _mostParts ||
        !hashes.every((hash) => hash is String && _hash.hasMatch(hash))) {
      throw const AccountFailed(AccountTrouble.damaged);
    }
    final parts = <String>[];
    var bytes = 0;
    for (final hash in hashes) {
      if (stopped()) return null;
      final answer = await _ask(way, 'GET', _path(route.id, 'chunks/$hash'));
      if (answer.status == 404) throw const AccountFailed(AccountTrouble.routeChanged);
      if (answer.status != 200) throw _failed(answer);
      bytes += answer.body.length;
      if (bytes > _mostBytes) throw const AccountFailed(AccountTrouble.routeTooLong);
      parts.add(answer.body);
      onShare(parts.length / hashes.length);
    }
    if (stopped()) return null;
    try {
      final taken = await _core().takeRoute(route.id, manifest.body, parts);
      if (taken is TakenRouteDamaged) throw const AccountFailed(AccountTrouble.damaged);
      return taken;
    } on CoreFailed catch (error) {
      debugPrint('route: ${error.failure}');
      throw const AccountFailed(AccountTrouble.damaged);
    }
  }
}
