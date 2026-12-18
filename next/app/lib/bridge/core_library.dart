/// The C functions of the Rust core (`next/crates/ffi/src/lib.rs`, where the contract is
/// written down). `hook/build.dart` builds the library and ties it to this file.
library;

import 'dart:ffi';

typedef ReplyNative = Void Function(Int32 id, Pointer<Uint8> data, Int32 len);

@Native<Int32 Function(Pointer<Uint8>, Int32, Pointer<NativeFunction<ReplyNative>>)>(
  symbol: 'fittin_start',
)
external int fittinStart(Pointer<Uint8> path, int len, Pointer<NativeFunction<ReplyNative>> reply);

@Native<Void Function(Int32, Pointer<Uint8>, Int32)>(symbol: 'fittin_send')
external void fittinSend(int id, Pointer<Uint8> request, int len);

@Native<Void Function(Pointer<Uint8>, Int32)>(symbol: 'fittin_free')
external void fittinFree(Pointer<Uint8> data, int len);

@Native<Void Function()>(symbol: 'fittin_stop')
external void fittinStop();

/// Answers handed to Dart and not yet given back. 0 unless something leaks.
@Native<Int32 Function()>(symbol: 'fittin_lent')
external int fittinLent();
