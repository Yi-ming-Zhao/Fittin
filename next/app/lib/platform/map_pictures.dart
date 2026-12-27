/// Pictures of a map for the route of a record. As in 1.6 they come through Fittin's own
/// server, which holds the key of the map provider and keeps nothing; it answers only to a
/// signed-in lifter. Without an account there are none, and the drawing stands on its own.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

abstract interface class MapPictures {
  /// There is an account to ask with.
  bool get available;

  /// The picture around one point, 600 × 360. Null when it could not be had.
  Future<Uint8List?> load({required double lat, required double lon, required int zoom});
}

class NoMapPictures implements MapPictures {
  const NoMapPictures();

  @override
  bool get available => false;

  @override
  Future<Uint8List?> load({required double lat, required double lon, required int zoom}) async =>
      null;
}

/// `POST <server>/v1/maps/area` of 1.6.
class RelayMapPictures implements MapPictures {
  RelayMapPictures({
    required this.server,
    required this.token,
    this.refresh,
    http.Client Function()? client,
  }) : _client = client ?? http.Client.new;

  final Uri server;

  /// The access token of the account; null when nobody is signed in.
  final String? Function() token;

  /// A new token after the old one was refused.
  final Future<String?> Function()? refresh;
  final http.Client Function() _client;

  static const _most = 2 * 1024 * 1024;

  @override
  bool get available => token() != null && _safe;

  /// The token only travels encrypted, except to a server on the developer's own machine.
  bool get _safe =>
      server.host.isNotEmpty &&
      (server.isScheme('https') ||
          kDebugMode && server.isScheme('http') && server.host == 'localhost');

  @override
  Future<Uint8List?> load({required double lat, required double lon, required int zoom}) async {
    if (!available) return null;
    final client = _client();
    try {
      return await _ask(client, {
        'latitude': lat,
        'longitude': lon,
        'zoom': zoom,
      }).timeout(const Duration(seconds: 25));
    } on Exception {
      return null;
    } finally {
      client.close();
    }
  }

  Future<Uint8List?> _ask(http.Client client, Map<String, Object> body) async {
    var pass = token();
    for (var turn = 0; turn < 2 && pass != null; turn++) {
      final answer = await client.post(
        server.replace(path: '${server.path.replaceFirst(RegExp(r'/+$'), '')}/v1/maps/area'),
        headers: {'Authorization': 'Bearer $pass', 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (answer.statusCode == 401 && turn == 0 && refresh != null) {
        pass = await refresh!();
        continue;
      }
      final kind = (answer.headers['content-type'] ?? '').split(';').first;
      final picture = kind == 'image/png' || kind == 'image/jpeg';
      final fits = answer.bodyBytes.length <= _most;
      return answer.statusCode == 200 && picture && fits ? answer.bodyBytes : null;
    }
    return null;
  }
}
