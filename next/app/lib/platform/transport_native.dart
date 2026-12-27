import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'transport.dart';

Transport openTransport() => _HttpTransport();

class _HttpTransport implements Transport {
  /// Made on first use: an app without an account never opens a connection.
  late final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = 'Fittin';

  @override
  Future<ServerAnswer> send(
    String method,
    Uri url,
    Map<String, String> headers, [
    String? body,
  ]) async {
    HttpClientRequest? request;
    Future<ServerAnswer> talk() async {
      final asked = request = await _client.openUrl(method, url);
      // A server that sends the app elsewhere would get the token there.
      asked.followRedirects = false;
      headers.forEach(asked.headers.set);
      if (body != null) asked.add(utf8.encode(body));
      final response = await asked.close();
      return ServerAnswer(response.statusCode, await response.transform(utf8.decoder).join());
    }

    try {
      return await talk().timeout(answerTime);
    } on Exception {
      request?.abort();
      throw const Unreachable();
    }
  }
}
