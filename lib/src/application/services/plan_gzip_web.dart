import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<Uint8List> transformPlanGzip(
  Uint8List input, {
  required bool compress,
  required int limit,
}) async {
  final web.ReadableWritablePair pair;
  if (compress) {
    final gzip = web.CompressionStream('gzip');
    pair = web.ReadableWritablePair(
      readable: gzip.readable,
      writable: gzip.writable,
    );
  } else {
    final gzip = web.DecompressionStream('gzip');
    pair = web.ReadableWritablePair(
      readable: gzip.readable,
      writable: gzip.writable,
    );
  }
  final source = web.Blob([input.toJS].toJS).stream().pipeThrough(pair);
  final reader = web.ReadableStreamDefaultReader(source);
  final data = BytesBuilder();
  try {
    while (true) {
      final result = await reader.read().toDart;
      if (result.done) break;
      final bytes = (result.value as JSUint8Array).toDart;
      if (bytes.length + data.length > limit) {
        await reader.cancel().toDart;
        throw const FormatException('Plan exceeds the sharing size limit.');
      }
      data.add(bytes);
    }
    return data.takeBytes();
  } finally {
    reader.releaseLock();
  }
}
