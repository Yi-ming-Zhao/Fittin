import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'model_calls.dart';

ModelCalls openModelCalls() => _HttpCalls();

class _HttpCalls implements ModelCalls {
  @override
  Stream<String> send({required String url, required String key, required String body}) {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
    StreamSubscription<String>? pieces;
    late final StreamController<String> out;
    var over = false;

    void fail(Object error) {
      if (over) return;
      over = true;
      out.addError(switch (error) {
        CallRefused() || CallTimedOut() => error,
        TimeoutException() => const CallTimedOut(),
        _ => const CallUnreachable(),
      });
      client.close(force: true);
      out.close();
    }

    Future<void> start() async {
      final request = await client.postUrl(Uri.parse(url));
      // The key goes to this address only.
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.authorizationHeader, 'Bearer $key')
        ..set(HttpHeaders.acceptHeader, 'text/event-stream, application/json')
        ..contentType = ContentType('application', 'json', charset: 'utf-8');
      request.add(utf8.encode(body));
      final response = await request.close().timeout(firstWait);
      final text = response.transform(const Utf8Decoder(allowMalformed: true));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final said = StringBuffer();
        await for (final piece in text.timeout(nextWait)) {
          said.write(piece);
          if (said.length > refusalBytes) break;
        }
        throw CallRefused(response.statusCode, '$said');
      }
      if (over) return;
      pieces = text
          .timeout(nextWait)
          .listen(
            out.add,
            onError: fail,
            onDone: () {
              if (over) return;
              over = true;
              client.close();
              out.close();
            },
            cancelOnError: true,
          );
    }

    out = StreamController<String>(
      onListen: () => start().catchError(fail),
      onCancel: () {
        over = true;
        client.close(force: true);
        return pieces?.cancel();
      },
    );
    return out.stream;
  }
}
