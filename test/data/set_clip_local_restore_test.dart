import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:fittin_v2/src/data/set_clip_native.dart';
import 'package:fittin_v2/src/domain/set_clip_backup.dart';

class _Support extends PathProviderPlatform {
  _Support(this.dir);
  final Directory dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'native files recover original and annotations; existing set and different owner remain untouched',
    () async {
      final dir = await Directory.systemTemp.createTemp('fittin-clip-test-'),
          previous = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _Support(dir);
      addTearDown(() async {
        PathProviderPlatform.instance = previous;
        await dir.delete(recursive: true);
      });
      final first = sha256.convert([1]).toString(),
          second = sha256.convert([2]).toString();
      final original = Uint8List.fromList([0x1a, 0x45, 0xdf, 0xa3, 42]);
      final file = XFile.fromData(original, mimeType: 'video/webm');
      await saveSetClip(first, file, notes: ['0\tangle']);
      expect(await storedClipIds({second}), isEmpty);
      final b = SetClipBackup.decode((await backupSetClip(first))!.encode());
      await expectLater(
        saveSetClip(first, XFile.fromData(Uint8List.fromList([0]))),
        throwsStateError,
      );
      expect(await clipNotes(first, 'notes'), b.notes);
      await deleteSetClip(first);
      expect(await hasSetClip(first), false);
      await saveSetClip(
        second,
        XFile.fromData(b.video, mimeType: b.mime),
        notes: b.notes,
        marks: b.marks,
      );
      expect((await backupSetClip(second))!.video, original);
      expect(await clipNotes(second, 'notes'), ['0\tangle']);
      expect(await storedClipIds({first, second}), {second});
    },
  );
}
