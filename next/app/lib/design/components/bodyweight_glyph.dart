/// A bodyweight exercise's glyph (DESIGN.md §3).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';

/// A bodyweight exercise: a fine-line figure in a hairline circle, "Bodyweight" or
/// "Bodyweight + 10 kg" under it. Never "0 kg".
class BodyweightGlyph extends StatelessWidget {
  const BodyweightGlyph({super.key, this.added, this.unit = 'kg'});

  /// Extra load, already formatted ("10"), or null.
  final String? added;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final text = added == null ? s.t('bodyweight') : '${s.t('bodyweight')} + $added $unit';
    return Semantics(
      image: true,
      label: text,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: t.cardHairline, width: hairline(context)),
            ),
            child: Icon(Icons.accessibility_new_rounded, size: 30, color: t.fgDim),
          ),
          const SizedBox(height: Space.x2),
          Text(
            type.eyebrowText(text),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: type.eyebrow,
          ),
        ],
      ),
    );
  }
}
