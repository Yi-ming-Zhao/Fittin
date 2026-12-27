import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'scanner.dart';

Widget scannerView({
  required ValueChanged<String> onText,
  required Widget Function(BuildContext context, ScanTrouble trouble) trouble,
}) => _Scanner(onText: onText, trouble: trouble);

class _Scanner extends StatefulWidget {
  const _Scanner({required this.onText, required this.trouble});

  final ValueChanged<String> onText;
  final Widget Function(BuildContext context, ScanTrouble trouble) trouble;

  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _camera,
    onDetect: (capture) {
      for (final code in capture.barcodes) {
        final text = code.rawValue;
        if (text != null && text.isNotEmpty) return widget.onText(text);
      }
    },
    errorBuilder: (context, error) => widget.trouble(
      context,
      error.errorCode == MobileScannerErrorCode.permissionDenied
          ? ScanTrouble.denied
          : ScanTrouble.failed,
    ),
  );
}
