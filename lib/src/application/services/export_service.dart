import 'dart:convert';

import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/template_validation.dart';
import 'plan_gzip_native.dart'
    if (dart.library.js_interop) 'plan_gzip_web.dart';

class ExportService {
  static const sharePrefix = 'fittin-plan:';
  static const maxEncodedPayloadLength = 128 * 1024;
  static const maxCompressedBytes = 96 * 1024;
  static const maxDecodedBytes = 512 * 1024;

  static Future<String> exportTemplateToSharePayload(
    PlanTemplate template,
  ) async {
    // Keep nested engine metadata verbatim. Removing a "default" inside a
    // user-defined map can change the meaning of the shared plan.
    final raw = utf8.encode(
      jsonEncode(
        template,
        toEncodable: (value) {
          if (value is SetDefinition) {
            final encoded = value.toJson();
            if (value.dropTargets.isEmpty) encoded.remove('dropTargets');
            if (value.targetRpe == null) encoded.remove('targetRpe');
            if (!value.isAmrap) encoded.remove('isAmrap');
            if (value.setType.isEmpty) encoded.remove('setType');
            if (value.kind == SetKinds.working) encoded.remove('kind');
            return encoded;
          }
          return (value as dynamic).toJson();
        },
      ),
    );
    if (raw.length > maxDecodedBytes) {
      throw const FormatException('Plan exceeds the sharing size limit.');
    }
    final bytes = await transformPlanGzip(
      raw,
      compress: true,
      limit: maxCompressedBytes,
    );
    return '$sharePrefix${base64UrlEncode(bytes)}';
  }

  static Future<PlanTemplate> importTemplateFromSharePayload(
    String input,
  ) async {
    final text = input.trim();
    if (text.length > maxEncodedPayloadLength + sharePrefix.length) {
      throw const FormatException('Shared plan payload is too large.');
    }
    final payload = text.startsWith(sharePrefix)
        ? text.substring(sharePrefix.length)
        : text;
    // normalize accepts padded/unpadded Base64 and the legacy standard alphabet.
    final bytes = base64Url.decode(base64Url.normalize(payload));
    final zipped = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
    if (zipped && bytes.length > maxCompressedBytes) {
      throw const FormatException('Compressed plan is too large.');
    }
    final raw = zipped
        ? await transformPlanGzip(
            bytes,
            compress: false,
            limit: maxDecodedBytes,
          )
        : bytes;
    final map = jsonDecode(utf8.decode(raw));
    if (map is! Map<String, dynamic>) {
      throw const FormatException('Expected a shared plan.');
    }
    final template = PlanTemplate.fromJson(map);
    final result = TemplateValidation.validate(template);
    if (!result.isValid) throw FormatException(result.errors.first);
    return template;
  }
}
