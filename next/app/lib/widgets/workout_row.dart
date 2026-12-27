/// Workouts in a list: one card per group, with a hairline between its rows. A row is a
/// date block, the name and best sets, and how long and how much on the right. Used by
/// History (a card per month), Today and the workouts put away.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../app/strings.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'workout_strings.dart';

/// Around a row: with the date block of 46 px, two lines of text make a row of 64 px.
const _rowPadding = EdgeInsets.symmetric(horizontal: Space.x4, vertical: 9);
const _dateWidth = 42.0;

/// The card around the rows of a month, or of the last workouts.
class WorkoutGroup extends StatelessWidget {
  const WorkoutGroup({super.key, required this.children});

  /// [WorkoutRow]s or [WorkoutRowSkeleton]s.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final inset =
        _rowPadding.left + _dateWidth * MediaQuery.textScalerOf(context).scale(1) + Space.x3;
    return FittinCard(
      padding: EdgeInsets.zero,
      // The highlight of a pressed row keeps the card's corners.
      // The first and last rows keep clear of the round corners.
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              // From the names to the card's edge, so the dates read as one column.
              if (i > 0)
                Container(
                  height: hairline(context),
                  margin: EdgeInsets.only(left: inset),
                  color: t.borderSubtle,
                ),
              _RowPadding(
                _rowPadding +
                    EdgeInsets.only(
                      top: i == 0 ? Space.x1 : 0,
                      bottom: i == children.length - 1 ? Space.x1 : 0,
                    ),
                child: child,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The padding of a row, larger at the ends of its card; inside the row, so that the
/// highlight of a press fills the card's corners.
class _RowPadding extends InheritedWidget {
  const _RowPadding(this.value, {required super.child});

  final EdgeInsets value;

  static EdgeInsets of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RowPadding>()?.value ?? _rowPadding;

  @override
  bool updateShouldNotify(_RowPadding old) => old.value != value;
}

/// A row that is loading, the size of a [WorkoutRow].
class WorkoutRowSkeleton extends StatelessWidget {
  const WorkoutRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: _RowPadding.of(context),
    child: SizedBox(
      height: 46,
      child: Row(
        children: [
          SizedBox(
            width: _dateWidth * MediaQuery.textScalerOf(context).scale(1),
            child: const Align(
              alignment: Alignment.centerLeft,
              child: Skeleton(width: 28, height: 38),
            ),
          ),
          const SizedBox(width: Space.x3),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(widthFactor: 0.6, child: Skeleton(height: 14)),
                SizedBox(height: Space.x3),
                FractionallySizedBox(widthFactor: 0.85, child: Skeleton(height: 10)),
              ],
            ),
          ),
          const SizedBox(width: Space.x6),
          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Skeleton(width: 44, height: 14),
              SizedBox(height: Space.x3),
              Skeleton(width: 30, height: 10),
            ],
          ),
        ],
      ),
    ),
  );
}

class WorkoutRow extends StatelessWidget {
  const WorkoutRow({
    super.key,
    required this.card,
    this.onTap,
    this.withMonth = false,
    this.footer,
  });

  final WorkoutCard card;
  final VoidCallback? onTap;

  /// "21 Dec" under the number in place of the weekday: in a list without months.
  final bool withMonth;

  /// Under the row (days left, Restore).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final duration = card.totals.duration;
    final volume = card.totals.volume;
    return DayRow(
      at: card.startedAt,
      title: card.title.isEmpty ? WorkoutStrings(s).freeTraining : card.title,
      value: duration == null ? null : durationText(s, duration),
      lines: _best(s),
      note: volume.value > 0 ? volumeText(volume) : null,
      withMonth: withMonth,
      footer: footer,
      onTap: onTap,
    );
  }

  /// The best sets of its first two exercises, which are a program's main lifts:
  /// "Squat 120 × 5 · Bench 85 × 5"; then the first alone, for when both do not fit.
  /// A set never breaks inside. Without any, the names of the exercises.
  List<String> _best(Strings s) {
    final best = [
      for (final line in card.lines)
        if (line.best != null) '${line.name} ${shortSet(s, line.best!)}',
    ];
    final all = (best.isNotEmpty ? best : [for (final line in card.lines) line.name])
        .take(2)
        .map((text) => text.replaceAll(' ', '\u00a0'))
        .toList();
    return [all.join(' · '), if (all.length > 1) all.first];
  }
}

/// Something of a day, in a list: a date block, a name and a line, and two facts on the right.
class DayRow extends StatelessWidget {
  const DayRow({
    super.key,
    required this.at,
    required this.title,
    this.titleWidget,
    this.titleIcon,
    this.value,
    this.lines = const [],
    this.note,
    this.withMonth = false,
    this.footer,
    this.onTap,
  });

  /// Milliseconds since 1970.
  final double at;
  final String title;

  /// In place of the title's text: a number with its unit.
  final Widget? titleWidget;

  /// Before the title, in the colour of cardio.
  final IconData? titleIcon;

  /// Right of the title.
  final String? value;

  /// Under the title: the first that fits on one line.
  final List<String> lines;

  /// Under the value.
  final String? note;
  final bool withMonth;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final day = DateTime.fromMillisecondsSinceEpoch(at.round());
    final facts = type.numInline.copyWith(fontSize: 14, height: 20 / 14, color: t.fgDim);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _dateWidth * scale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${day.day}', maxLines: 1, style: type.numberAt(26).copyWith(height: 28 / 26)),
              const SizedBox(height: 2),
              Text(
                withMonth ? _month(day, s.zh) : weekdayText(s, day),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                // Tracked less than an eyebrow, to keep the block narrow.
                style: type.eyebrow.copyWith(letterSpacing: s.zh ? 0.2 : 0.8),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  if (titleIcon != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      // An icon stands on the line of the text; its middle belongs to that of
                      // the letters.
                      child: Transform.translate(
                        offset: const Offset(0, 3.5),
                        child: Icon(titleIcon, size: 18, color: t.info),
                      ),
                    ),
                  Expanded(
                    child:
                        titleWidget ??
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.heading,
                        ),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: Space.x3),
                    Text(value!, style: facts),
                  ],
                ],
              ),
              if (lines.isNotEmpty || note != null) const SizedBox(height: Space.x1),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: lines.isEmpty
                        ? const SizedBox.shrink()
                        : FirstFit(
                            children: [
                              for (final text in lines)
                                Text(
                                  text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.label.copyWith(
                                    color: t.fgMuted,
                                    fontFeatures: tabular,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  if (note != null) ...[
                    const SizedBox(width: Space.x3),
                    Text(note!, style: facts.copyWith(color: t.fgMuted)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
    final content = Padding(
      padding: _RowPadding.of(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: footer == null
            ? row
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  row,
                  const SizedBox(height: Space.x1),
                  footer!,
                ],
              ),
      ),
    );
    if (onTap == null) return content;
    // A row of a card does not shrink on its own; only its highlight shows.
    return Pressable(onTap: onTap, pressedScale: 1, child: content);
  }

  static String _month(DateTime day, bool zh) => zh
      ? '${day.month}月'
      : const [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ][day.month - 1];
}
