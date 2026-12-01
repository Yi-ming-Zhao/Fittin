import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Uncompressed, length-delimited local transfer. The digest covers metadata
/// as well as movie bytes; the manifest never selects a destination or owner.
class SetClipBackup {
  SetClipBackup(this.video, this.mime, this.notes, this.marks);
  final Uint8List video;
  final String mime;
  final List<String> notes, marks;
  static const maxVideo = 256 * 1024 * 1024, maxMetadata = 2 * 1024 * 1024;
  static const header = 44, maxSize = header + maxVideo + maxMetadata;
  static const magic = 'FITCLIP1';

  void _validate() {
    if (video.isEmpty ||
        video.length > maxVideo ||
        !RegExp(r'^video/[a-zA-Z0-9.+-]{1,60}$').hasMatch(mime) ||
        notes.length > 5000 ||
        marks.length > 5000) {
      throw const FormatException('Invalid clip');
    }
    for (final note in notes) {
      final tab = note.indexOf('\t');
      if (tab < 1 ||
          note.length > 512 ||
          (int.tryParse(note.substring(0, tab)) ?? -1) < 0) {
        throw const FormatException('Invalid clip note');
      }
    }
    for (final mark in marks) {
      final m = jsonDecode(mark);
      if (m is! Map ||
          m['ms'] is! int ||
          (m['ms'] as int) < 0 ||
          m['xy'] is! List) {
        throw const FormatException('Invalid frame mark');
      }
      final points = m['xy'] as List;
      if (points.length < 2 ||
          points.length > 3 ||
          points.any(
            (p) =>
                p is! List ||
                p.length != 2 ||
                p.any((n) => n is! num || !n.isFinite || n < 0 || n > 1),
          )) {
        throw const FormatException('Invalid frame geometry');
      }
    }
  }

  Uint8List encode() {
    _validate();
    final meta = utf8.encode(
      jsonEncode({'mime': mime, 'notes': notes, 'marks': marks}),
    );
    if (meta.length > maxMetadata) {
      throw const FormatException('Annotations too large');
    }
    final out = Uint8List(header + meta.length + video.length);
    out.setAll(0, ascii.encode(magic));
    ByteData.sublistView(out).setUint32(8, meta.length);
    out.setAll(header, meta);
    out.setAll(header + meta.length, video);
    out.setAll(12, sha256.convert(Uint8List.sublistView(out, header)).bytes);
    return out;
  }

  static SetClipBackup decode(Uint8List data) {
    if (data.length <= header ||
        data.length > maxSize ||
        ascii.decode(Uint8List.sublistView(data, 0, 8), allowInvalid: true) !=
            magic) {
      throw const FormatException('Not a clip backup');
    }
    final size = ByteData.sublistView(data).getUint32(8), start = header + size;
    if (size > maxMetadata ||
        start >= data.length ||
        data.length - start > maxVideo) {
      throw const FormatException('Invalid clip length');
    }
    final hash = sha256.convert(Uint8List.sublistView(data, header)).bytes;
    for (var i = 0; i < 32; i++) {
      if (hash[i] != data[12 + i]) {
        throw const FormatException('Damaged backup');
      }
    }
    final meta = jsonDecode(
      utf8.decode(Uint8List.sublistView(data, header, start)),
    );
    if (meta is! Map ||
        meta['mime'] is! String ||
        meta['notes'] is! List ||
        meta['marks'] is! List) {
      throw const FormatException('Invalid clip metadata');
    }
    return SetClipBackup(
      Uint8List.sublistView(data, start),
      meta['mime'],
      List<String>.from(meta['notes']),
      List<String>.from(meta['marks']),
    ).._validate();
  }
}
