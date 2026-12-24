/// The sheets of Today: which day to train, the whole day, and the maxes of the plan.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/common.dart' show PadKind, showPad;
import '../../widgets/plan_view.dart';
import 'today_strings.dart';

/// 1.6's "Choose today's workout": the days of this week. Answers the one chosen.
Future<int?> chooseDay(BuildContext context, {required RunView run, required int? shown}) {
  final w = TodayStrings(context.appRead.s);
  return showFittinSheet<int>(
    context,
    title: w.chooseDay,
    builder: (sheet) {
      final type = sheet.type;
      final t = sheet.tokens;
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(w.chooseDaySub, style: type.body.copyWith(color: t.fgDim)),
            const SizedBox(height: Space.x5),
            for (final day in run.days)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.x2),
                child: _DayRow(
                  key: Key('day-${day.day}'),
                  day: day,
                  next: day.day == run.nextDay,
                  selected: day.day == shown,
                  onTap: () => Navigator.of(sheet).pop(day.day),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    super.key,
    required this.day,
    required this.next,
    required this.selected,
    required this.onTap,
  });

  final DayCard day;
  final bool next;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = TodayStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final number = w.day(day.day + 1);
    final state = day.done
        ? w.done
        : next
        ? w.next
        : null;
    return FittinCard(
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: day.done
                  ? t.accentDim
                  : next
                  ? t.accent
                  : null,
              border: day.done || next
                  ? null
                  : Border.all(color: t.border, width: hairline(context)),
            ),
            child: day.done
                ? Icon(Icons.check_rounded, size: 20, color: t.accent)
                : Text(
                    '${day.day + 1}',
                    style: type.numInline.copyWith(color: next ? t.accentInk : t.fgDim),
                  ),
          ),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  day.name.isEmpty ? number : day.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.heading.copyWith(color: day.done ? t.fgDim : t.fg),
                ),
                const SizedBox(height: 2),
                Text(
                  day.exercises.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(color: t.fgMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  [?state, w.about(day.minutes)].join(' · '),
                  style: type.label.copyWith(
                    color: next ? t.accent : t.fgDim,
                    fontFeatures: tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Every set of the day with last time under it.
Future<void> showDay(BuildContext context, {required String title, required PlannedDay day}) {
  final w = TodayStrings(context.appRead.s);
  return showFittinSheet<void>(
    context,
    title: title,
    eyebrow: [w.dayPlan, w.about(day.minutes)].join(' · '),
    tall: true,
    builder: (_) => SingleChildScrollView(child: PlanView(day: day)),
  );
}

/// The maxes the plan works with; a tap changes one.
Future<void> showMaxes(BuildContext context) {
  final w = TodayStrings(context.appRead.s);
  return showFittinSheet<void>(
    context,
    title: w.maxes,
    builder: (sheet) {
      final app = sheet.app;
      final s = app.s;
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(w.maxesSub, style: sheet.type.body.copyWith(color: sheet.tokens.fgDim)),
            const SizedBox(height: Space.x5),
            RowGroup(
              children: [
                for (final max in app.home?.run?.maxes ?? const <MaxView>[])
                  SettingsRow(
                    label: liftName(max.name),
                    sub: kindText(s, max.kind),
                    value: max.max == null ? s.t('notSet') : weightText(max.max!),
                    onTap: () => editMax(sheet, max),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Asks for one max on the pad and saves it.
Future<void> editMax(BuildContext context, MaxView max) async {
  final app = context.appRead;
  final s = app.s;
  final unit = max.max?.unit ?? app.unit;
  final result = await showPad(
    context,
    kind: PadKind.weight,
    title: s.t('setMaxTitle', {'name': liftName(max.name), 'kind': kindText(s, max.kind)}),
    message: kindHelp(s, max.kind),
    value: max.max?.value,
    unit: unitText(unit),
  );
  final value = result?.value;
  if (value == null || value <= 0) return;
  final id = newId();
  final weight = Weight(value: value, unit: unit);
  Future<void> send() async {
    final home = await app.attempt(
      () => app.core.setMax(id: id, lift: max.lift, max: weight),
      retry: send,
    );
    if (home != null) app.showHome(home);
  }

  await send();
}
