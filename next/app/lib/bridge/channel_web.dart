import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'core.dart';

/// Built by tool/build_web_core.sh into web/core/.
const _workerUrl = 'core/worker.js';

CoreChannel openCoreChannel({required String databasePath, bool demo = false}) =>
    WebCoreChannel(demo: demo);

extension type _Reply._(JSObject _) implements JSObject {
  external int get id;
  external JSArrayBuffer? get reply;
  external String? get error;
}

extension type _Ask._(JSObject _) implements JSObject {
  external factory _Ask({required int id, required JSArrayBuffer request});
}

/// The core in a worker of this page (`next/crates/web/js/worker.js`). The database is
/// held by one tab at a time; in a second tab every request fails with [CoreUnavailable].
class WebCoreChannel implements CoreChannel {
  /// With [demo] the core runs in memory and leaves the site's database alone.
  WebCoreChannel({bool demo = false})
    : _worker = web.Worker(
        (demo ? '$_workerUrl?demo=1' : _workerUrl).toJS,
        web.WorkerOptions(type: 'module'),
      ) {
    _worker.onmessage = ((web.MessageEvent event) => _onReply(event.data as _Reply)).toJS;
    _worker.onerror = ((web.Event event) {
      _fail('the core worker stopped: ${_describe(event)}');
    }).toJS;
  }

  final web.Worker _worker;
  final _waiting = <int, Completer<Uint8List>>{};
  int _nextId = 0;
  String? _closed;

  @override
  Future<Uint8List> send(Uint8List request) {
    final closed = _closed;
    if (closed != null) return Future.error(CoreUnavailable(closed));
    final id = _nextId = (_nextId + 1) & 0x7fffffff;
    final completer = _waiting[id] = Completer<Uint8List>();
    // A copy, because the buffer moves to the worker and is gone from this side.
    final buffer = Uint8List.fromList(request).buffer.toJS;
    _worker.postMessage(_Ask(id: id, request: buffer), [buffer].toJS);
    return completer.future;
  }

  @override
  Future<void> close() async => _fail('the channel was closed');

  void _onReply(_Reply message) {
    final completer = _waiting.remove(message.id);
    if (completer == null) return;
    final reply = message.reply;
    if (reply != null) {
      completer.complete(reply.toDart.asUint8List());
    } else {
      completer.completeError(CoreUnavailable(message.error ?? 'no reason given'));
    }
  }

  void _fail(String why) {
    if (_closed != null) return;
    _closed = why;
    // Ends the worker, which lets go of the database files.
    _worker.terminate();
    final waiting = _waiting.values.toList();
    _waiting.clear();
    for (final completer in waiting) {
      completer.completeError(CoreUnavailable(why));
    }
  }

  static String _describe(web.Event event) =>
      event.isA<web.ErrorEvent>() ? (event as web.ErrorEvent).message : event.type;
}
