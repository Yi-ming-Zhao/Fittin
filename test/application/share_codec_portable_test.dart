import 'dart:convert';

import 'package:fittin_v2/src/application/services/export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'shares Unicode, null and default-valued engine metadata losslessly',
    () async {
      // Stable v1 gzip sample, generated outside Dart. No platform asset
      // channel or native database is needed to verify the wire format.
      final seed = await ExportService.importTemplateFromSharePayload(
        'fittin-plan:H4sIAAAAAAAC_1WOMQ7CMAxFr4I8V0IdWDoCCwMLjKhCIbXSiDaNYldQVZ04D1yAA8ExCLSQIk_f_-nZLegMEihQCdlABEaU6PPzdn3cL5PpZMsOjeLcVxmSdNqyrown_MLmgpAg2bW9RDaywOBYDPFUuWNV8wjM4kAtxfssntFJ_Wc7oJH5qFr9lnvrkCgo5gNJLNTYUAptArXuE-HwCQunkDdofZxFoA2jIc0NJHGXRuDq4uNKu--8AIKi99ArAQAA',
      );
      expect(seed.name, '训练 / Strength');
      final template = seed.copyWith(
        name: '训练 / Strength',
        engineConfig: {
          ...seed.engineConfig,
          'custom': {'intensity': 1, 'rest': null},
        },
      );
      final payload = await ExportService.exportTemplateToSharePayload(
        template,
      );
      expect(
        base64Url
            .decode(payload.substring(ExportService.sharePrefix.length))
            .take(2),
        [0x1f, 0x8b],
      );
      expect(
        await ExportService.importTemplateFromSharePayload('  $payload\n'),
        template,
      );
      final legacy = base64Encode(utf8.encode(jsonEncode(template.toJson())));
      expect(
        await ExportService.importTemplateFromSharePayload(legacy),
        template,
      );
    },
  );
}
