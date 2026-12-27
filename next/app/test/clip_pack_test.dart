// The file with videos of sets, and that it is refused when a byte of it is wrong.
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:fittin/platform/clip_pack.dart';
import 'package:flutter_test/flutter_test.dart';

/// Read in pieces of seven bytes, as a file comes in pieces.
ClipBytes bytes(List<int> all) => ClipBytes(all.length, (from, to) async* {
  for (var at = from; at < to; at += 7) {
    yield all.sublist(at, at + 7 < to ? at + 7 : to);
  }
});

Future<Uint8List> pack(List<PackedClip> clips) async =>
    Uint8List.fromList((await packClips(clips).toList()).expand((part) => part).toList());

void main() {
  final first = List.generate(50, (i) => i), second = [9, 9, 9];

  test('what is packed comes out again, one after the other', () async {
    final file = await pack([
      (words: '{"mime":"视频","bytes":50}', video: bytes(first)),
      (words: '{"bytes":3}', video: bytes(second)),
    ]);
    final found = await openClips(bytes(file));
    expect(found.map((clip) => clip.words), ['{"mime":"视频","bytes":50}', '{"bytes":3}']);
    expect(await found[0].video.all(0, 50), first);
    expect(await found[0].video.all(10, 20), first.sublist(10, 20));
    expect(await found[1].video.all(0, 3), second);
  });

  test('a file as 1.7 writes it', () async {
    // `SetClipBackup.encode`: it does not say how long the video is.
    final words = utf8.encode('{"mime":"video/mp4","notes":[],"marks":[]}');
    final file = Uint8List(44 + words.length + first.length)
      ..setAll(0, ascii.encode('FITCLIP1'))
      ..setAll(44, words)
      ..setAll(44 + words.length, first);
    ByteData.sublistView(file).setUint32(8, words.length);
    file.setAll(12, sha256.convert(Uint8List.sublistView(file, 44)).bytes);
    final found = await openClips(bytes(file));
    expect(await found.single.video.all(0, 50), first);
  });

  test('a file that is no such file, or damaged anywhere, is refused', () async {
    final file = await pack([(words: '{"bytes":50}', video: bytes(first))]);
    Future<void> refused(List<int> wrong) =>
        expectLater(openClips(bytes(wrong)), throwsFormatException);
    for (var at = 0; at < file.length; at++) {
      await refused([...file]..[at] ^= 1);
    }
    for (final length in [1, 44, 50, file.length - 1]) {
      await refused(file.sublist(0, length));
    }
    await refused([...file, 0]);
    expect(await openClips(bytes([])), isEmpty);
  });
}
