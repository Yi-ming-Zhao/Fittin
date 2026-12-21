/// The small letter-spaced line above a title or a group: where am I.
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color, this.maxLines = 1});

  final String text;
  final Color? color;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Text(
      type.eyebrowText(text),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: color == null ? type.eyebrow : type.eyebrow.copyWith(color: color),
    );
  }
}
