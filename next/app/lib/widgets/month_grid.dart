/// A month of the calendar, whole weeks from Monday, with the way to the months around it:
/// the training calendar, and the day a workout is moved to.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../app/strings.dart';
import '../design/design.dart';

/// Days of the calendar, not of 24 hours: a clock change moves nothing.
DateTime addDays(DateTime day, int days) => DateTime(day.year, day.month, day.day + days);

DateTime monthOf(DateTime day) => DateTime(day.year, day.month);

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    this.first,
    required this.last,
    required this.onMonth,
    this.sub,
    required this.cell,
  });

  /// The first day of the month that is shown.
  final DateTime month;

  /// The first and last month there are. Without [first] it goes back as far as one likes.
  final DateTime? first;
  final DateTime last;
  final ValueChanged<DateTime> onMonth;

  /// Under the name of the month: "12 workouts · 96 t".
  final String? sub;
  final Widget Function(DateTime day) cell;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final after = DateTime(month.year, month.month + 1);
    final earlier = first == null || month.isAfter(first!)
        ? () => onMonth(DateTime(month.year, month.month - 1))
        : null;
    final later = month.isBefore(last) ? () => onMonth(after) : null;
    final start = addDays(month, 1 - month.weekday);
    final weeks = ((month.weekday - 1 + addDays(after, -1).day) / 7).ceil();
    return GestureDetector(
      onHorizontalDragEnd: (drag) {
        final v = drag.primaryVelocity ?? 0;
        if (v > 80) earlier?.call();
        if (v < -80) later?.call();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StepArrow(
                key: const Key('month-before'),
                icon: Icons.chevron_left_rounded,
                label: _earlier(s),
                onTap: earlier,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      monthText(s, month.year, month.month),
                      key: const Key('month'),
                      style: type.heading,
                    ),
                    if (sub != null)
                      Text(
                        sub!,
                        textAlign: TextAlign.center,
                        style: type.label.copyWith(
                          color: t.fgMuted,
                          fontWeight: FontWeight.w400,
                          fontFeatures: tabular,
                        ),
                      ),
                  ],
                ),
              ),
              StepArrow(
                key: const Key('month-after'),
                icon: Icons.chevron_right_rounded,
                label: _later(s),
                onTap: later,
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          const WeekdayLetters(),
          const SizedBox(height: Space.x1),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: switch (addDays(start, week * 7 + i)) {
                      final day when day.month == month.month => cell(day),
                      _ => const SizedBox(height: Targets.min),
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _earlier(Strings s) => s.zh ? '上个月' : 'Earlier month';
  static String _later(Strings s) => s.zh ? '下个月' : 'Later month';
}

/// The letters of the days over a grid.
class WeekdayLetters extends StatelessWidget {
  const WeekdayLetters({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        for (final letter in (context.s.zh ? '一二三四五六日' : 'MTWTFSS').split(''))
          Expanded(
            child: Text(
              letter,
              textAlign: TextAlign.center,
              style: context.type.eyebrow.copyWith(letterSpacing: 0),
            ),
          ),
      ],
    ),
  );
}

/// A way to the days before or after.
class StepArrow extends StatelessWidget {
  const StepArrow({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: SizedBox.square(
        dimension: Targets.min,
        child: Icon(icon, size: 24, color: onTap == null ? t.fgFaint : t.fgDim),
      ),
    );
  }
}

/// A small mark in the corner of a day, cut out of what is under it.
class DayMark extends StatelessWidget {
  const DayMark(this.color, {super.key, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size + 4,
    height: size + 4,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: context.tokens.surfaceSolid, width: 2),
    ),
  );
}

/// A day of the grid: its number on [fill], ringed when it is chosen, outlined today.
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    this.fill,
    this.ink,
    this.mark,
    required this.today,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final DateTime day;

  /// The colour of the day and the ink on it; without them a quiet number.
  final Color? fill, ink;

  /// The colour of something else that was done on this day: a dot in the corner.
  final Color? mark;
  final bool today, selected;
  final String label;

  /// Null for a day that cannot be chosen: one still to come.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final quiet = onTap == null ? t.fgFaint : t.fgDim;
    return Pressable(
      onTap: onTap,
      selected: selected,
      haptic: Haptic.selection,
      overlay: false,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: SizedBox(
        height: Targets.min,
        child: Center(
          child: Stack(
            children: [
              AnimatedContainer(
                duration: Motion.of(context, Motion.small),
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: selected ? t.fg : t.fg.withValues(alpha: 0),
                    width: 1.5,
                  ),
                ),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(Radii.inner),
                    border: today ? Border.all(color: t.accent, width: 1.5) : null,
                  ),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Text(
                      '${day.day}',
                      style: context.type.numInline.copyWith(
                        fontSize: 15,
                        height: 1.2,
                        color: ink ?? (today ? t.accent : quiet),
                        fontWeight: fill == null ? FontWeight.w400 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (mark != null) Positioned(right: 0, top: 0, child: DayMark(mark!)),
            ],
          ),
        ),
      ),
    );
  }
}
