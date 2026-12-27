import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'model_calls.dart';

ModelCalls openModelCalls() => _FetchCalls();

/// Straight from the page to the service. The service has to let web pages ask it (CORS);
/// one that does not looks like one that cannot be reached.
class _FetchCalls implements ModelCalls {
  @override
  Stream<String> send({required String url, required String key, required String body}) {
    final abort = web.AbortController();
    late final StreamController<String> out;
    var over = false;

    void fail(Object error) {
      if (over) return;
      over = true;
      abort.abort();
      out.addError(switch (error) {
        CallRefused() || CallTimedOut() => error,
        TimeoutException() => const CallTimedOut(),
        _ => const CallUnreachable(),
      });
      out.close();
    }

    Future<void> start() async {
      final headers = web.Headers()
        ..set('Authorization', 'Bearer $key')
        ..set('Content-Type', 'application/json')
        ..set('Accept', 'text/event-stream, application/json');
      final response = await web.window
          .fetch(
            url.toJS,
            web.RequestInit(
              method: 'POST',
              headers: headers,
              body: body.toJS,
              signal: abort.signal,
              // The key goes to this address only, and no page is told where it came from.
              redirect: 'error',
              credentials: 'omit',
              referrerPolicy: 'no-referrer',
            ),
          )
          .toDart
          .timeout(firstWait);
      if (!response.ok) {
        final said = (await response.text().toDart.timeout(nextWait)).toDart;
        throw CallRefused(
          response.status,
          said.length > refusalBytes ? said.substring(0, refusalBytes) : said,
        );
      }
      final reader = response.body?.getReader() as web.ReadableStreamDefaultReader?;
      if (reader == null) throw const CallUnreachable();
      // Keeps the start of a letter whose end is in the next piece.
      final letters = const Utf8Decoder(
        allowMalformed: true,
      ).startChunkedConversion(StringConversionSink.fromStringSink(_Sink(out)));
      while (!over) {
        final piece = await reader.read().toDart.timeout(nextWait);
        if (over) return;
        if (piece.done) break;
        letters.add((piece.value! as JSUint8Array).toDart);
      }
      if (over) return;
      letters.close();
      over = true;
      unawaited(out.close());
    }

    out = StreamController<String>(
      onListen: () => start().catchError(fail),
      onCancel: () {
        over = true;
        abort.abort();
      },
    );
    return out.stream;
  }
}

/// Hands every piece of text on.
class _Sink implements StringSink {
  _Sink(this._out);

  final StreamController<String> _out;

  @override
  void write(Object? text) {
    final piece = '$text';
    if (piece.isNotEmpty && !_out.isClosed) _out.add(piece);
  }

  @override
  void writeAll(Iterable<dynamic> parts, [String separator = '']) => write(parts.join(separator));

  @override
  void writeCharCode(int code) => write(String.fromCharCode(code));

  @override
  void writeln([Object? text = '']) => write('$text\n');
}
