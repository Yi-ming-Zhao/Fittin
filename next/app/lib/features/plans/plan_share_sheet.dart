/// A plan as a code: to scan from this screen, or to copy and send as text.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plans_api.dart';
import 'plans_strings.dart';

/// Shares the program [id], or [form] as it is now.
Future<void> showPlanShare(
  BuildContext context, {
  required String name,
  String? id,
  ProgramForm? form,
}) => showFittinSheet<void>(
  context,
  title: context.appRead.s.ps('share'),
  eyebrow: name,
  builder: (_) => _Share(name: name, id: id, form: form),
);

class _Share extends StatefulWidget {
  const _Share({required this.name, required this.id, required this.form});

  final String name;
  final String? id;
  final ProgramForm? form;

  @override
  State<_Share> createState() => _ShareState();
}

class _ShareState extends State<_Share> {
  ProgramCode? _code;
  QrCode? _qr;

  /// It cannot be shared: too large, or not finished.
  bool _refused = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final loaded = await app.attempt(() async {
      final form = widget.form;
      final code = form == null
          ? await app.core.shareProgram(widget.id!)
          : await app.core.shareForm(form);
      final qr = code != null && code.fitsQr ? await app.core.qrCode(code.qr) : null;
      return (code, qr);
    }, retry: again(_load));
    if (loaded == null || !mounted) return;
    setState(() {
      _code = loaded.$1;
      _qr = loaded.$2;
      _refused = _code == null;
    });
  }

  /// The browser did not let the text be copied: it is shown, to be copied by hand.
  bool _shown = false;

  Future<void> _copy() async {
    final app = context.appRead;
    try {
      await Clipboard.setData(ClipboardData(text: _code!.text));
    } on Object {
      if (mounted) setState(() => _shown = true);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    app.say(app.s.ps('copied'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final code = _code, qr = _qr;
    if (_refused) {
      return EmptyState(
        icon: Icons.qr_code_2_rounded,
        title: s.ps('shareNotTitle'),
        body: s.ps(widget.form == null ? 'shareTooLarge' : 'shareNotReady'),
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (code != null && qr == null)
            FittinCard(
              child: EmptyState(
                icon: Icons.qr_code_2_rounded,
                title: s.ps('shareNoQrTitle'),
                body: s.ps('shareNoQrBody'),
              ),
            )
          else ...[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: qr == null
                      ? const Skeleton(height: 300, radius: Radii.card)
                      : QrView(code: qr, label: s.ps('qrOf', {'name': widget.name})),
                ),
              ),
            ),
            const SizedBox(height: Space.x4),
            Text(
              s.ps('shareHow'),
              textAlign: TextAlign.center,
              style: type.label.copyWith(color: t.fgDim),
            ),
          ],
          const SizedBox(height: Space.x5),
          if (_shown) ...[
            Text(s.ps('copyByHand'), style: type.label.copyWith(color: t.fgDim)),
            const SizedBox(height: Space.x2),
            Container(
              constraints: const BoxConstraints(maxHeight: 132),
              padding: const EdgeInsets.all(Space.x3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.inner),
                border: Border.all(color: t.border, width: hairline(context)),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  code!.text,
                  key: const Key('share-text'),
                  style: type.label.copyWith(color: t.fgDim),
                ),
              ),
            ),
            const SizedBox(height: Space.x4),
          ],
          PrimaryButton(
            key: const Key('share-copy'),
            icon: Icons.copy_rounded,
            label: s.ps('copyText'),
            onPressed: code == null ? null : _copy,
          ),
        ],
      ),
    );
  }
}

/// A QR code on white with its empty margin, whatever the palette: a camera needs both.
class QrView extends StatelessWidget {
  const QrView({super.key, required this.code, required this.label});

  final QrCode code;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card),
      child: CustomPaint(key: const Key('qr'), painter: _QrPainter(code), size: Size.infinite),
    ),
  );
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.code);

  final QrCode code;

  /// Squares of white around the code.
  static const _margin = 4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
    final side = code.size;
    final square = size.shortestSide / (side + 2 * _margin);
    final dark = Path();
    for (var y = 0; y < side; y++) {
      // Squares next to each other are one box, so no light shows between them.
      for (var x = 0; x < side; x++) {
        if (!code.dark[y * side + x]) continue;
        final from = x;
        while (x + 1 < side && code.dark[y * side + x + 1]) {
          x++;
        }
        dark.addRect(
          Rect.fromLTRB(
            (from + _margin) * square,
            (y + _margin) * square,
            (x + 1 + _margin) * square,
            // A little into the next row, for the same reason.
            (y + 1.04 + _margin) * square,
          ),
        );
      }
    }
    canvas.drawPath(
      dark,
      Paint()
        ..color = const Color(0xFF000000)
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.code != code;
}
