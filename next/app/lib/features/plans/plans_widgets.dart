/// Small pieces the screens of the Plans tab share.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plan_words.dart';
import 'plans_strings.dart';

/// A small outlined word that is not a button: a day's name on a plan card (1.6).
class HairTag extends StatelessWidget {
  const HairTag(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: t.border, width: hairline(context)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.type.label.copyWith(color: color ?? t.fgDim),
      ),
    );
  }
}

/// An accent dot and a short state: "Active · Week 5 of 12".
class ActiveMark extends StatelessWidget {
  const ActiveMark(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
        ),
        const SizedBox(width: Space.x2),
        Flexible(child: Eyebrow(text, color: t.accent)),
      ],
    );
  }
}

/// Days a week, weeks and exercises, in three equal columns.
class PlanStats extends StatelessWidget {
  const PlanStats({super.key, required this.program, this.large = false});

  final ProgramCard program;

  /// On the plan's own page the numbers are larger.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in [
          (s.ps('daysAWeek'), program.daysAWeek),
          (s.ps('weeks'), program.weeks),
          (s.ps('exercises'), program.exercises),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: Space.x1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Shrinks before it is cut: three words share a 320 px phone.
                  FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(label)),
                  SizedBox(height: large ? Space.x2 : Space.x1),
                  BigNum('$value', size: large ? NumSize.stat : NumSize.inline),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Asks for the name of a plan. Null when it was closed.
Future<String?> showPlanNameSheet(BuildContext context, String name) => showFittinSheet<String>(
  context,
  title: context.appRead.s.ps('rename'),
  eyebrow: name,
  builder: (_) => _NameSheet(name),
);

class _NameSheet extends StatefulWidget {
  const _NameSheet(this.name);

  final String name;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _text = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop(_text.text.trim());

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const Key('plan-name'),
        controller: _text,
        autofocus: true,
        maxLength: 80,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        style: context.type.body,
        buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
        onSubmitted: (_) => _done(),
      ),
      const SizedBox(height: Space.x4),
      ValueListenableBuilder(
        valueListenable: _text,
        builder: (context, text, _) => PrimaryButton(
          key: const Key('plan-name-done'),
          label: context.s.ps('rename'),
          onPressed: text.text.trim().isEmpty ? null : _done,
        ),
      ),
    ],
  );
}

/// A hairline across a card.
class PlanDivider extends StatelessWidget {
  const PlanDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: hairline(context), color: context.tokens.borderSubtle);
}

/// One sentence of how a weight moves, with a mark for its direction.
class MoveLine extends StatelessWidget {
  const MoveLine(this.move, {super.key});

  final Move move;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: Space.x1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(
              switch (move.kind) {
                MoveKind.up => Icons.north_east_rounded,
                MoveKind.step => Icons.east_rounded,
                MoveKind.reset => Icons.replay_rounded,
                MoveKind.note => Icons.remove_rounded,
              },
              size: 16,
              color: t.fgMuted,
            ),
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(move.text, style: context.type.body.copyWith(color: t.fgDim)),
          ),
        ],
      ),
    );
  }
}

/// A number that opens a pad.
class NumberCell extends StatelessWidget {
  const NumberCell({
    super.key,
    required this.value,
    this.unit,
    this.empty = '',
    required this.label,
    required this.onTap,
  });

  final String? value;
  final String? unit;

  /// What stands there without a value.
  final String empty;

  /// What it is, for screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final value = this.value;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      semanticLabel: '$label, ${value == null ? empty : [value, ?unit].join(' ')}',
      excludeChildSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.min),
        padding: const EdgeInsets.symmetric(horizontal: Space.x2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.inner),
          border: Border.all(color: t.border, width: hairline(context)),
        ),
        child: value == null
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(empty, style: type.label.copyWith(color: t.fgMuted)),
              )
            : BigNum(value, unit: unit, size: NumSize.inline, align: Alignment.center),
      ),
    );
  }
}
