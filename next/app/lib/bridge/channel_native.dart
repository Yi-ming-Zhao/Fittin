import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'core.dart';
import 'core_library.dart';

CoreChannel openCoreChannel({required String databasePath, bool demo = false}) =>
    NativeCoreChannel(databasePath);

/// The core on its own thread in this process. There is one core per process, so opening
/// a second channel takes it away from the first.
class NativeCoreChannel implements CoreChannel {
  NativeCoreChannel(String databasePath) {
    _reply = NativeCallable<ReplyNative>.listener(_onReply);
    final path = utf8.encode(databasePath);
    final started = _withBytes(
      path,
      (data) => fittinStart(data, path.length, _reply.nativeFunction),
    );
    if (started != 0) {
      // The core refused before it stopped the one before, so nothing changed hands.
      _reply.close();
      _closed = true;
      throw CoreUnavailable('the core refused the database path $databasePath');
    }
    // The core stopped the channel before this one, and will not call it again.
    _current?._abandon('another channel was opened');
    _current = this;
  }

  static NativeCoreChannel? _current;

  late final NativeCallable<ReplyNative> _reply;
  final _waiting = <int, Completer<Uint8List>>{};
  int _nextId = 0;
  bool _closed = false;

  @override
  Future<Uint8List> send(Uint8List request) {
    if (_closed) return Future.error(const CoreUnavailable('the channel is closed'));
    final id = _nextId = (_nextId + 1) & 0x7fffffff;
    final completer = _waiting[id] = Completer<Uint8List>();
    _withBytes(request, (data) => fittinSend(id, data, request.length));
    return completer.future;
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    // Returns when the database is closed and the core will not call `_reply` again.
    fittinStop();
    _current = null;
    _abandon('the channel was closed');
  }

  /// Called when the core is no longer this channel's.
  void _abandon(String why) {
    if (_closed) return;
    _closed = true;
    final waiting = _waiting.values.toList();
    _waiting.clear();
    for (final completer in waiting) {
      completer.completeError(CoreUnavailable(why));
    }
    // Answers the core sent before it stopped may still be on their way to this isolate.
    // A timer runs after them, so each one is still received and its bytes given back.
    Timer.run(_reply.close);
  }

  void _onReply(int id, Pointer<Uint8> data, int len) {
    final completer = _waiting.remove(id);
    // The bytes are the core's until they are given back, so copy first.
    final bytes = completer == null ? null : Uint8List.fromList(data.asTypedList(len));
    fittinFree(data, len);
    if (bytes != null) completer!.complete(bytes);
  }

  static T _withBytes<T>(Uint8List bytes, T Function(Pointer<Uint8> data) use) {
    final data = malloc<Uint8>(bytes.isEmpty ? 1 : bytes.length);
    try {
      data.asTypedList(bytes.length).setAll(0, bytes);
      return use(data);
    } finally {
      malloc.free(data);
    }
  }
}
