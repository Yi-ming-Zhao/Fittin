import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'models/workout_log.dart';
import 'personal_training_file.dart';
import 'set_clip_backup.dart';

String localSetClipId(String? owner, String log, String slot, String set) =>
    sha256.convert(utf8.encode(jsonEncode([owner, log, slot, set]))).toString();
typedef ClipSlot = ({String log, String slot, String set});
Iterable<ClipSlot> recordedClipSlots(WorkoutLog l) sync* {
  for (final e in l.exercises) {
    for (final (i, s) in e.sets.indexed) {
      yield (log: l.logId, slot: e.exerciseId, set: s.id ?? 'legacy-$i');
    }
  }
}

/// An indexed archive of completed workouts, not a device image. Offsets,
/// references and all file checksums are checked before a restore can write.
class StrengthArchive {
  StrengthArchive(this.history, this.media);
  final String history;
  final Map<ClipSlot, Uint8List> media;
  static const limit = 128 * 1024 * 1024, header = 44, magic = 'FITHIST1';
  Uint8List encode() {
    final idx = utf8.encode(
      jsonEncode({
        'history': history,
        'files': [
          for (final item in media.entries)
            [item.key.log, item.key.slot, item.key.set, item.value.length],
        ],
      }),
    );
    final total = media.values.fold(
      header + idx.length,
      (n, v) => n + v.length,
    );
    if (total > limit) throw const FormatException('Archive exceeds 128 MiB');
    final out = Uint8List(total)
      ..setAll(0, ascii.encode(magic))
      ..setAll(header, idx);
    ByteData.sublistView(out).setUint32(8, idx.length);
    var offset = header + idx.length;
    for (final b in media.values) {
      out.setAll(offset, b);
      offset += b.length;
    }
    out.setAll(12, sha256.convert(Uint8List.sublistView(out, header)).bytes);
    return out;
  }

  static StrengthArchive decode(Uint8List bytes) {
    if (bytes.length <= header ||
        bytes.length > limit ||
        ascii.decode(Uint8List.sublistView(bytes, 0, 8), allowInvalid: true) !=
            magic) {
      throw const FormatException('Invalid strength archive');
    }
    final indexEnd = header + ByteData.sublistView(bytes).getUint32(8);
    if (indexEnd > bytes.length) {
      throw const FormatException('Invalid index size');
    }
    final check = sha256.convert(Uint8List.sublistView(bytes, header)).bytes;
    for (var i = 0; i < 32; i++) {
      if (bytes[12 + i] != check[i]) {
        throw const FormatException('Damaged archive');
      }
    }
    final index = jsonDecode(
      utf8.decode(Uint8List.sublistView(bytes, header, indexEnd)),
    );
    if (index is! Map ||
        index['history'] is! String ||
        index['files'] is! List) {
      throw const FormatException('Invalid archive index');
    }
    final history = index['history'] as String;
    final workouts = PersonalTrainingFile.readBundle(history).logs;
    final slots = {for (final l in workouts) ...recordedClipSlots(l)};
    final files = <ClipSlot, Uint8List>{};
    var offset = indexEnd;
    for (final item in index['files'] as List) {
      if (item is! List ||
          item.length != 4 ||
          item[0] is! String ||
          item[1] is! String ||
          item[2] is! String ||
          item[3] is! int) {
        throw const FormatException('Invalid slot');
      }
      final slot = (
        log: item[0] as String,
        slot: item[1] as String,
        set: item[2] as String,
      );
      final size = item[3] as int;
      if (!slots.contains(slot) ||
          files.containsKey(slot) ||
          size <= 0 ||
          size > bytes.length - offset) {
        throw const FormatException('Invalid attachment');
      }
      final file = Uint8List.sublistView(bytes, offset, offset + size);
      SetClipBackup.decode(file);
      files[slot] = file;
      offset += size;
    }
    if (offset != bytes.length) {
      throw const FormatException('Unexpected trailing bytes');
    }
    return StrengthArchive(history, files);
  }
}
