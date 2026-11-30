import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> transformPlanGzip(
  Uint8List input, {
  required bool compress,
  required int limit,
}) async {
  final sink = _LimitedSink(limit);
  final codec = compress ? gzip.encoder : gzip.decoder;
  final source = codec.startChunkedConversion(sink);
  for (var i = 0; i < input.length; i += 1024) {
    source.add(
      Uint8List.sublistView(input, i, (i + 1024).clamp(0, input.length)),
    );
  }
  source.close();
  return sink.data.takeBytes();
}

class _LimitedSink extends ByteConversionSinkBase {
  _LimitedSink(this.limit);
  final int limit;
  final data = BytesBuilder();
  @override
  void add(List<int> chunk) {
    if (data.length + chunk.length > limit) {
      throw const FormatException('Plan exceeds the sharing size limit.');
    }
    data.add(chunk);
  }

  @override
  void close() {}
}
