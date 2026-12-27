/// A file with videos of sets, that of 1.7 ("fittinclip"). For each video: `FITCLIP1`, the
/// length of the words before it in four bytes, the SHA-256 of all that follows, the words,
/// the video. Only the last one, or that of 1.7, does not say how long it is. What the
/// words mean, the core knows.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const _magic = 'FITCLIP1';
const _head = 44;

/// Of the words before a video.
const _maxWords = 2 * 1024 * 1024;

/// Something that is read piece by piece, never as a whole.
class ClipBytes {
  const ClipBytes(this.length, this.read);

  final int length;
  final Stream<List<int>> Function(int from, int to) read;

  Future<Uint8List> all(int from, int to) async {
    final bytes = BytesBuilder(copy: false);
    await read(from, to).forEach(bytes.add);
    return bytes.takeBytes();
  }
}

/// A video in a file: the words before it, and where it is.
typedef PackedClip = ({String words, ClipBytes video});

/// The file with [clips], in pieces.
Stream<List<int>> packClips(List<PackedClip> clips) async* {
  for (final (:words, :video) in clips) {
    final text = utf8.encode(words);
    Stream<List<int>> body() async* {
      yield text;
      yield* video.read(0, video.length);
    }

    final sum = await sha256.bind(body()).first;
    final head = Uint8List(_head)
      ..setAll(0, ascii.encode(_magic))
      ..setAll(12, sum.bytes);
    ByteData.sublistView(head).setUint32(8, text.length);
    yield head;
    yield* body();
  }
}

/// The videos in a [file]. Throws a [FormatException] for another kind of file and for a
/// damaged one.
Future<List<PackedClip>> openClips(ClipBytes file) async {
  final found = <PackedClip>[];
  var at = 0;
  while (at < file.length) {
    if (file.length - at <= _head) throw const FormatException('too short');
    final head = await file.all(at, at + _head);
    final length = ByteData.sublistView(head).getUint32(8), start = at + _head + length;
    if (ascii.decode(head.sublist(0, 8), allowInvalid: true) != _magic ||
        length > _maxWords ||
        start >= file.length) {
      throw const FormatException('no videos');
    }
    final words = utf8.decode(await file.all(at + _head, start));
    final bytes = switch (jsonDecode(words)) {
      {'bytes': final int bytes} => bytes,
      _ => file.length - start,
    };
    final end = start + bytes;
    if (bytes < 1 || end > file.length) throw const FormatException('too short');
    final sum = await sha256.bind(file.read(at + _head, end)).first;
    if (sum != Digest(head.sublist(12))) throw const FormatException('damaged');
    found.add((
      words: words,
      video: ClipBytes(bytes, (from, to) => file.read(start + from, start + to)),
    ));
    at = end;
  }
  return found;
}
