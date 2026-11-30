import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _photoFile(String photoId) async {
  if (!RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(photoId)) {
    throw const FormatException('Invalid photo identifier.');
  }
  final support = await getApplicationSupportDirectory();
  return File('${support.path}/progress_photos/$photoId.image');
}

Future<void> discardUncommittedPhoto(String photoId) async {
  final file = await _photoFile(photoId);
  if (await file.exists()) await file.delete();
}

Future<String> cacheProgressPhotoBytes(String photoId, List<int> bytes) async {
  final target = await _photoFile(photoId);
  await target.parent.create(recursive: true);
  final temporary = File('${target.path}.tmp');
  await temporary.writeAsBytes(bytes, flush: true);
  if (await target.exists()) await target.delete();
  await temporary.rename(target.path);
  return target.path;
}
