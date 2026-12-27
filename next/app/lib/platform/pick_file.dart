import 'dart:convert';

import 'package:file_selector/file_selector.dart';

/// More than the training of a lifetime. What is larger is some other file, and reading it
/// could take all the memory of a phone.
const _mostBytes = 128 * 1024 * 1024;

/// The text of a file the lifter chooses, or null when none was chosen. The kinds are wide:
/// a file that went through a chat or a mail often comes out as another one.
Future<String?> pickText() async {
  const files = XTypeGroup(
    label: 'JSON',
    extensions: ['json'],
    mimeTypes: ['application/json', 'text/plain', 'application/octet-stream'],
    uniformTypeIdentifiers: ['public.json', 'public.text', 'public.data'],
  );
  final file = await openFile(acceptedTypeGroups: const [files]);
  if (file == null) return null;
  if (await file.length() > _mostBytes) return '';
  return utf8.decode(await file.readAsBytes(), allowMalformed: true);
}
