/// Sets after a top set that depend on how hard it was: a share of it, and a smaller one when
/// the lifter rated it RPE 9 or more.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../../../widgets/set_sheets.dart' show showRepsPad;
import '../plans_strings.dart';
import '../plans_widgets.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'slot_changes.dart';

/// Every change goes to [onChanged] at once; null is off. [load] is the weight the sets have
/// without a rating.
Future<void> showRatedSheet(
  BuildContext context, {
  required GroupForm group,
  required String load,
  required ValueChanged<RatedForm?> onChanged,
}) {
  final s = context.appRead.s;
  return showFittinSheet<void>(
    context,
    title: s.es('ratedTitle'),
    eyebrow: '${group.sets} × ${repsForm(s, group.reps)}',
    builder: (sheet) => _Rated(rated: group.rated, load: load, onChanged: onChanged),
  );
}

class _Rated extends StatefulWidget {
  const _Rated({required this.rated, required this.load, required this.onChanged});

  final RatedForm? rated;
  final String load;
  final ValueChanged<RatedForm?> onChanged;

  @override
  State<_Rated> createState() => _RatedState();
}

class _RatedState extends State<_Rated> {
  late RatedForm? _rated = widget.rated;

  void _set(RatedForm? rated) {
    setState(() => _rated = rated);
    widget.onChanged(rated);
  }

  Future<void> _edit({required bool hard}) async {
    final s = context.appRead.s;
    final now = _rated!;
    final share = await showRepsPad(
      context,
      title: s.es(hard ? 'ratedHard' : 'ratedShare'),
      eyebrow: s.ps('backoff'),
      value: shareLeft(hard ? now.hard : now.percent),
      unit: '%',
    );
    if (share == null || share < 1 || share > 99 || !mounted) return;
    final less = shareLeft(share);
    _set(hard ? now.copyWith(hard: less) : now.copyWith(percent: less));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final rated = _rated;
    Widget share(String key, String label, double less, {required bool hard}) => Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(child: Text(label, style: type.body)),
          ),
          const SizedBox(width: Space.x3),
          SizedBox(
            width: 112,
            child: NumberCell(
              key: Key(key),
              value: number1(shareLeft(less)),
              unit: '%',
              label: label,
              onTap: () => _edit(hard: hard),
            ),
          ),
        ],
      ),
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FittinCard(
            padding: EdgeInsets.zero,
            child: SwitchRow(
              key: const Key('rated-switch'),
              label: s.es('rated'),
              sub: ratedRule(s, rated ?? usualRated),
              value: rated != null,
              onChanged: (on) => _set(on ? usualRated : null),
            ),
          ),
          if (rated != null) ...[
            const SizedBox(height: Space.x4),
            share('rated-share', s.es('ratedShare'), rated.percent, hard: false),
            share('rated-hard', s.es('ratedHard'), rated.hard, hard: true),
            if (rated.hard <= rated.percent)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.x2),
                child: Text(
                  s.es('ratedNotLighter'),
                  key: const Key('rated-wrong'),
                  style: type.label.copyWith(color: t.warning),
                ),
              ),
            const SizedBox(height: Space.x2),
            Text(
              s.es('ratedElse', {'load': widget.load}),
              style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
            ),
          ],
          const SizedBox(height: Space.x3),
        ],
      ),
    );
  }
}
