/// What is different between two states of a plan, in the words of the editor: for the steps
/// that can be undone, and for a draft next to a plan that was saved elsewhere.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/state.dart';
import '../../../bridge/core.dart' hide listEquals;
import '../../../design/design.dart';
import '../plans_strings.dart';
import 'editor_strings.dart';
import '../plan_words.dart';
import 'editor_words.dart';
import 'plan_draft.dart';
import 'plan_editor.dart';

@immutable
class Difference {
  const Difference(this.place, this.one, this.other);

  /// "Weeks 1–12 · Squat Focus · Squat"
  final String place;

  /// What each of the two has there.
  final String one, other;
}

/// Where [one] and [other] differ, from the name of the plan down to the sets of an
/// exercise. Weeks next to each other with the same difference are one.
List<Difference> differences(Strings s, PlanDraft one, PlanDraft other) {
  final none = s.es('diffNone');
  final found = <Difference>[
    if (one.base.name.text != other.base.name.text)
      Difference(s.es('diffName'), one.base.name.text, other.base.name.text),
    if (one.base.description.text != other.base.description.text)
      Difference(s.es('about'), one.base.description.text, other.base.description.text),
    if (one.base.repeats != other.base.repeats)
      Difference(
        s.es('atEnd'),
        s.es(one.base.repeats ? 'atEndRepeats' : 'atEndStops'),
        s.es(other.base.repeats ? 'atEndRepeats' : 'atEndStops'),
      ),
  ];
  final a = [for (final at in one.runs) ...one.run(at)!.weeks];
  final b = [for (final at in other.runs) ...other.run(at)!.weeks];
  if (a.length != b.length) {
    found.add(Difference(s.es('weeks'), '${a.length}', '${b.length}'));
  }
  // The first and last week of each difference.
  final open = <(String, String, String), (int, int)>{};
  final byWeek = <((String, String, String), (int, int))>[];
  void put(int week, String place, String mine, String theirs) {
    final key = (place, mine, theirs);
    final span = open[key];
    if (span != null && span.$2 == week - 1) {
      open[key] = (span.$1, week);
      return;
    }
    if (span != null) byWeek.add((key, span));
    open[key] = (week, week);
  }

  final sameRules = identical(one.base.tracks, other.base.tracks);
  bool sameSlot(SlotForm left, SlotForm right) =>
      left == right && (sameRules || one.track(left.track) == other.track(right.track));
  bool sameDay(DayForm left, DayForm right) =>
      identical(left, right) && sameRules ||
      left.name.text == right.name.text &&
          left.slots.length == right.slots.length &&
          left.slots.indexed.every((slot) => sameSlot(slot.$2, right.slots[slot.$1]));
  bool sameWeek(WeekForm left, WeekForm right) =>
      identical(left, right) && sameRules ||
      left.kind == right.kind &&
          left.days.length == right.days.length &&
          left.days.indexed.every((day) => sameDay(day.$2, right.days[day.$1]));

  for (final (i, j) in _pairs(a, b, sameWeek)) {
    // How many weeks there are is said above.
    if (i == null || j == null) continue;
    final (left, right) = (a[i], b[j]);
    if (sameRules && identical(left, right)) continue;
    if (left.kind != right.kind) put(j, '', _kind(s, left.kind), _kind(s, right.kind));
    for (final (d, e) in _pairs(left.days, right.days, sameDay)) {
      final mine = d == null ? null : left.days[d], theirs = e == null ? null : right.days[e];
      final x = mine == null ? none : dayName(s, mine, d!);
      final y = theirs == null ? none : dayName(s, theirs, e!);
      if (mine == null || theirs == null || mine.name.text != theirs.name.text) {
        put(j, s.es('dayN', {'n': (e ?? d!) + 1}), x, y);
      }
      if (mine == null || theirs == null) continue;
      for (final (k, l) in _pairs(mine.slots, theirs.slots, sameSlot)) {
        final from = k == null ? null : mine.slots[k], to = l == null ? null : theirs.slots[l];
        if (from != null && to != null && sameSlot(from, to)) continue;
        final before = from == null ? none : _slot(s, one, from);
        final after = to == null ? none : _slot(s, other, to);
        final place = '$x · ${(from ?? to)!.name.text}';
        // The same sets, moved another way, or another rest or note.
        final details = before == after;
        put(
          j,
          place,
          details ? s.es('diffDetails') : before,
          details ? s.es('diffDetails') : after,
        );
      }
    }
  }
  byWeek.addAll([for (final MapEntry(:key, :value) in open.entries) (key, value)]);
  byWeek.sort((x, y) => x.$2.$1.compareTo(y.$2.$1));
  for (final ((place, mine, theirs), (first, last)) in byWeek) {
    final weeks = first == last
        ? s.ps('week1', {'i': first + 1})
        : s.ps('weekSpan', {'i': first + 1, 'j': last + 1});
    found.add(Difference([weeks, if (place.isNotEmpty) place].join(' · '), mine, theirs));
  }
  if (found.isEmpty && one.form != other.form) {
    found.add(Difference(s.es('wholePlan'), s.es('diffDetails'), s.es('diffDetails')));
  }
  return found;
}

/// What stands for what in two lists: the same beginning and the same end belong together, so
/// that one more in the middle is one more, and not a change of all that follow.
List<(int?, int?)> _pairs<T>(List<T> a, List<T> b, bool Function(T, T) same) {
  final short = a.length < b.length ? a.length : b.length;
  var head = 0, tail = 0;
  while (head < short && same(a[head], b[head])) {
    head++;
  }
  while (tail < short - head && same(a[a.length - 1 - tail], b[b.length - 1 - tail])) {
    tail++;
  }
  final long = (a.length > b.length ? a.length : b.length) - tail;
  return [
    for (var i = 0; i < long; i++) (i < a.length - tail ? i : null, i < b.length - tail ? i : null),
    for (var i = tail; i > 0; i--) (a.length - i, b.length - i),
  ];
}

String _kind(Strings s, WeekKind kind) => weekKindText(s, kind) ?? s.es('kindNormal');

/// "Squat: 3 × 5+ working weight → 4 × 3+ working weight"
String _slot(Strings s, PlanDraft draft, SlotForm slot) {
  final track = draft.track(slot.track);
  final steps = slot.groups.isNotEmpty || track == null
      ? [slot.groups]
      : [for (final stage in track.stages) stage.groups];
  final texts = <String>[];
  for (final groups in steps) {
    final text = workLines(
      s,
      draft,
      slot,
      groups,
    ).map((line) => '${line.sets} ${line.load}').join(', ');
    if (texts.lastOrNull != text) texts.add(text);
  }
  return '${slot.name.text}: ${texts.join(' → ')}';
}

/// Every step since the editor was opened, the newest first. A tap goes to it.
Future<void> showSteps(BuildContext context, PlanEditor editor) {
  final s = editor.s;
  // Going from one to another changes none of them.
  final all = editor.steps.$1;
  final what = [
    for (var i = 1; i < all.length; i++) differences(s, all[i - 1], all[i]).firstOrNull,
  ];
  return showFittinSheet<void>(
    context,
    title: s.es('history'),
    eyebrow: editor.draft!.base.name.text,
    builder: (sheet) => ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final now = editor.steps.$2;
        final t = context.tokens;
        String? sub(int i) => switch (i == 0 ? null : what[i - 1]) {
          null => null,
          Difference(:final one, :final other) when one == other => one,
          Difference(:final one, :final other) => '$one  →  $other',
        };

        return SingleChildScrollView(
          child: RowGroup(
            children: [
              for (var i = all.length - 1; i >= 0; i--)
                SettingsRow(
                  key: Key('step-$i'),
                  label: i == 0 ? s.es('historyFirst') : what[i - 1]?.place ?? s.es('diffDetails'),
                  sub: sub(i),
                  chevron: false,
                  trailing: i == now ? Icon(Icons.check_rounded, color: t.accent) : null,
                  onTap: i == now ? null : () => editor.goTo(i),
                ),
            ],
          ),
        );
      },
    ),
  );
}

enum StaleChoice { copy, reload }

/// The plan was saved elsewhere while this draft was open: what differs, and what can be
/// done. The draft is not touched by looking.
Future<StaleChoice?> showStale(BuildContext context, PlanDraft mine, PlanDraft saved) {
  final s = context.appRead.s;
  final found = differences(s, mine, saved);
  return showFittinSheet<StaleChoice>(
    context,
    title: s.es('newerTitle'),
    eyebrow: mine.base.name.text,
    builder: (sheet) {
      final t = sheet.tokens;
      final type = sheet.type;
      final quiet = type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400);
      Widget side(String name, String text) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text.rich(
          TextSpan(
            text: '$name  ',
            style: quiet,
            children: [
              TextSpan(
                text: text.isEmpty ? s.es('diffNone') : text,
                style: type.label.copyWith(color: t.fgDim),
              ),
            ],
          ),
        ),
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.es('newerBody'), style: type.body.copyWith(color: t.fgDim)),
          const SizedBox(height: Space.x3),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                key: const Key('stale-differences'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (found.isEmpty) Text(s.es('diffSame'), style: quiet),
                  for (final one in found) ...[
                    Container(height: hairline(sheet), color: t.borderSubtle),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.x3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(one.place, style: type.body.copyWith(fontWeight: FontWeight.w500)),
                          side(s.es('diffMine'), one.one),
                          side(s.es('diffSaved'), one.other),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.x3),
          PrimaryButton(
            key: const Key('stale-copy'),
            label: s.es('saveAsCopy'),
            onPressed: () => Navigator.of(sheet).pop(StaleChoice.copy),
          ),
          const SizedBox(height: Space.x1),
          TextAction(
            key: const Key('stale-reload'),
            label: s.es('staleReload'),
            danger: true,
            onPressed: () => Navigator.of(sheet).pop(StaleChoice.reload),
          ),
        ],
      );
    },
  );
}
