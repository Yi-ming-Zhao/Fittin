import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'transport.dart';

Transport openTransport() => _FetchTransport();

class _FetchTransport implements Transport {
  @override
  Future<ServerAnswer> send(
    String method,
    Uri url,
    Map<String, String> headers, [
    String? body,
  ]) async {
    final sent = web.Headers();
    headers.forEach((name, value) => sent.set(name, value));
    final request = web.RequestInit(
      method: method,
      headers: sent,
      // The cookie with the refresh token, which no script can read.
      credentials: 'include',
      cache: 'no-store',
      redirect: 'error',
      signal: web.AbortSignal.timeout(answerTime.inMilliseconds),
    );
    if (body != null) request.body = body.toJS;
    try {
      final response = await web.window.fetch(url.toString().toJS, request).toDart;
      return ServerAnswer(response.status, (await response.text().toDart).toDart);
    } on Object {
      throw const Unreachable();
    }
  }
}
