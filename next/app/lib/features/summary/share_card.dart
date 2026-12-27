/// A finished workout as a picture and as text, to send to a friend: the day, what it adds
/// up to, and the best set of each exercise. Nothing about the lifter is on it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_strings.dart';
import 'summary_screen.dart' show volumeParts;
import 'summary_strings.dart';

/// The exercises with a set that is done.
List<EntryView> _doneEntries(WorkoutView view) => [
  for (final entry in view.entries)
    if (_work(entry).isNotEmpty) entry,
];

List<SetView> _work(EntryView entry) => [
  for (final set in entry.sets)
    if (set.done != null && set.role is! RoleWarmup) set,
];

/// The set of [entry] with the highest estimated max, or its first one.
SetView _top(EntryView entry) =>
    _work(entry)
        .reduce((best, set) => (set.e1rm?.value ?? 0) > (best.e1rm?.value ?? 0) ? set : best);

/// "102.5 kg × 3", "BW × 8", "45 s".
String _setText(Strings s, SetView set) {
  final done = set.done!;
  final weight = done.weight;
  if (isTimed(set)) {
    final time = '${done.reps} ${s.ss('secsUnit')}';
    return weight == null ? time : '${weightText(weight)} × $time';
  }
  return '${weight == null ? s.su('bw') : weightText(weight)} × ${done.reps}';
}

String _when(Strings s, WorkoutView view) => [
  dateText(s, view.startedAt),
  if (view.totals.duration != null) durationText(s, view.totals.duration!),
].join(' · ');

/// The workout in plain lines, one for each exercise:
/// "Bench Press: 102.5 kg × 3 @8, 97.5 kg × 3".
String workoutAsText(Strings s, WorkoutView view) {
  final totals = view.totals;
  final (volume, unit) = volumeParts(totals.volume);
  return [
    workoutTitle(s, view.title),
    _when(s, view),
    '',
    for (final entry in _doneEntries(view))
      '${entry.exercise.name}: ${[for (final set in _work(entry)) '${_setText(s, set)}${set.done!.rpe == null ? '' : ' @${number(set.done!.rpe!)}'}'].join(', ')}',
    '',
    [
      if (totals.volume.value > 0) '${s.su('volume')} $volume $unit',
      s.sun('setsDone', totals.setsDone),
    ].join(' · '),
  ].join('\n');
}

/// The picture, always [size] large: it does not follow the phone it is made on.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.view});

  final WorkoutView view;

  /// 3 : 4, as chats and photo apps show it whole; three pixels each make 1080 × 1440.
  static const size = Size(360, 480);
  static const pixels = 3.0;

  static const _rows = 6;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final totals = view.totals;
    final (volume, volumeUnit) = totals.volume.value > 0 ? volumeParts(totals.volume) : ('—', '');
    final best = totals.best;
    final entries = _doneEntries(view);
    // One more line fits instead of "1 more".
    final shown = entries.length <= _rows + 1 ? entries : entries.take(_rows).toList();
    Widget line() => Container(height: 1, color: t.divider);
    Widget stat(String label, String value, String? unit) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(label)),
          const SizedBox(height: 6),
          BigNum(value, unit: unit),
        ],
      ),
    );
    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: FittinCanvas(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(_when(s, view), style: type.label)),
                    Text(
                      'Fittin',
                      style: type.label.copyWith(color: t.accent, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(workoutTitle(s, view.title), maxLines: 1, style: type.display),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    stat(s.su('volume'), volume, volumeUnit),
                    const SizedBox(width: Space.x3),
                    stat(s.su('sets'), '${totals.setsDone}', null),
                    const SizedBox(width: Space.x3),
                    if (best != null)
                      stat(s.su('topE1rm'), estimateNumber(best.e1rm), unitText(best.e1rm.unit)),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in shown) ...[
                        line(),
                        Expanded(
                          child: _Line(
                            entry: entry,
                            record: view.records.any((one) => one.exercise.id == entry.exercise.id),
                          ),
                        ),
                      ],
                      line(),
                      if (shown.length < entries.length)
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              s.su('shareMore', {'n': entries.length - shown.length}),
                              style: type.label,
                            ),
                          ),
                        )
                      else if (shown.length <= _rows)
                        // Few exercises stand under the numbers, not spread over the picture.
                        Spacer(flex: _rows + 1 - shown.length),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.entry, required this.record});

  final EntryView entry;

  /// The lifter never did this exercise as well before.
  final bool record;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return Row(
      children: [
        Expanded(
          child: Text(
            entry.exercise.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.body.copyWith(color: t.fg),
          ),
        ),
        const SizedBox(width: Space.x3),
        if (record) ...[
          Icon(Icons.emoji_events_outlined, size: 16, color: t.accent),
          const SizedBox(width: 6),
        ],
        Text(_setText(s, _top(entry)), style: type.numInline),
      ],
    );
  }
}
