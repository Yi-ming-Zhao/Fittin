/// A finished workout for a friend: how the picture looks, one button to send it, and the
/// same as text.
library;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'share_card.dart';
import 'summary_strings.dart';

Future<void> showShare(BuildContext context, WorkoutView view) => showFittinSheet<void>(
  context,
  title: context.appRead.s.su('shareTitle'),
  builder: (_) => _Share(view: view),
);

class _Share extends StatefulWidget {
  const _Share({required this.view});

  final WorkoutView view;

  @override
  State<_Share> createState() => _ShareState();
}

class _ShareState extends State<_Share> {
  final _card = GlobalKey();
  bool _busy = false;

  Future<void> _picture() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.appRead;
    final sheet = Navigator.of(context);
    final card = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    var sent = false;
    try {
      final image = await card.toImage(pixelRatio: ShareCard.pixels);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      sent = await app.device.shareFile('fittin.png', png!.buffer.asUint8List(), type: 'image/png');
    } on Object {
      app.say(app.s.su('shareFailed'));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (sent) sheet.pop();
  }

  Future<void> _text() async {
    final app = context.appRead;
    await Clipboard.setData(ClipboardData(text: workoutAsText(app.s, widget.view)));
    if (!mounted) return;
    Navigator.of(context).pop();
    app.say(app.s.su('shareCopied'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final web = context.appRead.device.isWeb;
    const shape = BorderRadius.all(Radius.circular(Radii.card));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Semantics(
            image: true,
            label: s.su('sharePreview'),
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: shape,
                  border: Border.all(color: t.border),
                ),
                child: ClipRRect(
                  borderRadius: shape,
                  child: RepaintBoundary(
                    key: _card,
                    child: ShareCard(view: widget.view),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.x5),
        PrimaryButton(
          key: const Key('share-picture'),
          label: s.su(web ? 'savePicture' : 'sharePicture'),
          icon: web ? Icons.download_rounded : Icons.ios_share_rounded,
          loading: _busy,
          onPressed: _picture,
        ),
        const SizedBox(height: Space.x1),
        TextAction(key: const Key('share-text'), label: s.su('copyText'), onPressed: _text),
      ],
    );
  }
}
