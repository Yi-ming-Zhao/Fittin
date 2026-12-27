/// The sheets that the session and the summary share: a menu, the number pads and the whole
/// RPE scale.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../app/strings.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'set_strings.dart';

// ---- Menus ----

/// One line of a menu; the sheet closes before it runs.
typedef MenuLine = ({IconData icon, String label, String? sub, bool danger, VoidCallback onTap});

MenuLine menuLine(
  IconData icon,
  String label,
  VoidCallback onTap, {
  String? sub,
  bool danger = false,
}) => (icon: icon, label: label, sub: sub, danger: danger, onTap: onTap);

Future<void> showMenuSheet(
  BuildContext context, {
  required String title,
  String? eyebrow,
  required List<MenuLine> lines,
}) => showFittinSheet<void>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (sheet) => SingleChildScrollView(
    child: MenuLines(sheet: sheet, lines: lines),
  ),
);

class MenuLines extends StatelessWidget {
  const MenuLines({super.key, required this.sheet, required this.lines});

  final BuildContext sheet;
  final List<MenuLine> lines;

  @override
  Widget build(BuildContext context) => RowGroup(
    children: [
      for (final line in lines)
        SettingsRow(
          icon: line.icon,
          label: line.label,
          sub: line.sub,
          danger: line.danger,
          chevron: false,
          onTap: () {
            Navigator.of(sheet).pop();
            line.onTap();
          },
        ),
    ],
  );
}

// ---- Numbers ----

typedef PadWeight = ({double value, String unit});

/// Asks about a typed weight that is probably a slip. Null: it is fine.
typedef WeightCheck = Future<UnusualWeight?> Function(Weight typed);

/// The weight on big keys, in kg or lb. Null when closed.
Future<PadWeight?> showWeightPad(
  BuildContext context, {
  required String title,
  required String eyebrow,
  String? message,
  double? value,
  required String unit,
  List<QuickValue> quick = const [],
  WeightCheck? check,
}) => showFittinSheet<PadWeight>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (sheet) => SingleChildScrollView(
    child: _WeightPad(
      message: message,
      value: value,
      unit: unit,
      quick: quick,
      check: check,
      onDone: (value, unit) => Navigator.of(sheet).pop((value: value, unit: unit)),
      onClose: () => Navigator.of(sheet).pop(),
    ),
  ),
);

class _WeightPad extends StatefulWidget {
  const _WeightPad({
    required this.message,
    required this.value,
    required this.unit,
    required this.quick,
    required this.check,
    required this.onDone,
    required this.onClose,
  });

  final String? message;
  final double? value;
  final String unit;
  final List<QuickValue> quick;
  final WeightCheck? check;
  final void Function(double value, String unit) onDone;
  final VoidCallback onClose;

  @override
  State<_WeightPad> createState() => _WeightPadState();
}

class _WeightPadState extends State<_WeightPad> {
  late String unit = widget.unit;

  /// The typed weight that is asked about, and why.
  ({Weight typed, UnusualWeight why})? _asked;

  Future<void> _done(double value) async {
    final typed = Weight(
      value: value,
      unit: unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg(),
    );
    final why = await widget.check?.call(typed);
    if (!mounted) return;
    if (why == null) return widget.onDone(value, unit);
    HapticFeedback.heavyImpact();
    setState(() => _asked = (typed: typed, why: why));
  }

  void _forget() {
    if (_asked != null) setState(() => _asked = null);
  }

  /// The weight the pad starts with, in [unit], to a tenth.
  double? get _value {
    final value = widget.value;
    if (value == null || unit == widget.unit) return value;
    final other = unit == 'lb' ? value * 2.2046226218 : value / 2.2046226218;
    return (other * 10).round() / 10;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final value = _value;
    final asked = _asked;
    return NumberPad(
      key: ValueKey(unit),
      initial: value == null ? null : number(value),
      unit: unit,
      units: const ['kg', 'lb'],
      onUnit: (next) => setState(() {
        unit = next;
        _asked = null;
      }),
      onTyped: _forget,
      // "Last 100" is in the set's own unit.
      quick: unit == widget.unit ? widget.quick : const [],
      message: asked == null
          ? widget.message
          : s.ss('padUnusual', {
              'w': weightText(asked.typed),
              'n': number(asked.why.times),
              'last': weightText(asked.why.last),
            }),
      answers: asked == null ? null : _answers(s, asked.typed, asked.why.instead),
      doneLabel: s.t('set'),
      onDone: (text) {
        final typed = double.tryParse(text);
        typed == null ? widget.onClose() : unawaited(_done(typed));
      },
      onQuick: (value) => widget.onDone(value, unit),
    );
  }

  /// "Keep 1025 kg" and "Use 102.5 kg", or back to the keys when nothing better is known.
  Widget _answers(Strings s, Weight typed, Weight? instead) => Row(
    spacing: Space.x2,
    children: [
      Expanded(
        child: SlotButton(
          key: const Key('pad-keep'),
          height: Targets.gym,
          label: s.ss('padKeep', {'w': weightText(typed)}),
          onPressed: () => widget.onDone(typed.value, unitText(typed.unit)),
        ),
      ),
      Expanded(
        child: SlotButton(
          key: const Key('pad-instead'),
          height: Targets.gym,
          accent: true,
          label: instead == null ? s.ss('padChange') : s.ss('padUse', {'w': weightText(instead)}),
          onPressed: instead == null
              ? _forget
              : () => widget.onDone(instead.value, unitText(instead.unit)),
        ),
      ),
    ],
  );
}

/// Reps, or seconds. Null when closed.
Future<double?> showRepsPad(
  BuildContext context, {
  required String title,
  required String eyebrow,
  String? message,
  double? value,
  required String unit,
  List<QuickValue> quick = const [],
  String? doneLabel,
}) => showFittinSheet<double>(
  context,
  title: title,
  eyebrow: eyebrow,
  builder: (sheet) => SingleChildScrollView(
    child: NumberPad(
      initial: value == null ? null : number(value),
      decimal: false,
      unit: unit,
      message: message,
      quick: quick,
      doneLabel: doneLabel ?? context.appRead.s.t('set'),
      onDone: (text) => Navigator.of(sheet).pop(double.tryParse(text)),
      onQuick: (value) => Navigator.of(sheet).pop(value),
    ),
  ),
);

/// The RPE chosen in the picker: [value] null clears it.
class RpeChoice {
  const RpeChoice(this.value);
  final double? value;
}

/// Every RPE from 1 to 10 in half steps, with what the numbers mean.
Future<RpeChoice?> showRpePicker(BuildContext context, {required double? value}) {
  final s = context.appRead.s;
  return showFittinSheet<RpeChoice>(
    context,
    title: s.ss('rpeTitle'),
    eyebrow: 'RPE',
    builder: (sheet) {
      final t = sheet.tokens;
      final type = sheet.type;
      void choose(double? value) => Navigator.of(sheet).pop(RpeChoice(value));
      Widget cell(double rpe) => Expanded(
        child: Pressable(
          key: Key('rpe-${number(rpe)}'),
          onTap: () => choose(rpe),
          haptic: Haptic.selection,
          overlay: false,
          pressedScale: 0.94,
          selected: rpe == value,
          semanticLabel: 'RPE ${number(rpe)}',
          excludeChildSemantics: true,
          child: Container(
            height: Targets.gym,
            margin: const EdgeInsets.all(3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.card),
              color: rpe == value ? t.accentDim : null,
              border: Border.all(color: rpe == value ? t.accent : t.border, width: hairline(sheet)),
            ),
            child: Text(
              number(rpe),
              style: type.numInline.copyWith(color: rpe == value ? t.accent : t.fg),
            ),
          ),
        ),
      );
      // 6 to 10 first: what is used; below them the easy ones, quieter.
      Widget rows(List<double> values) => Column(
        children: [
          for (var i = 0; i < values.length; i += 5)
            Row(
              children: [
                for (var k = i; k < i + 5; k++)
                  k < values.length ? cell(values[k]) : const Expanded(child: SizedBox.shrink()),
              ],
            ),
        ],
      );
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            rows([for (var v = 6.0; v <= 10; v += 0.5) v]),
            const SizedBox(height: Space.x4),
            Eyebrow(s.ss('rpeEasy')),
            const SizedBox(height: Space.x2),
            rows([for (var v = 1.0; v < 6; v += 0.5) v]),
            const SizedBox(height: Space.x4),
            Text(s.t('rpeHelp'), style: type.label.copyWith(color: t.fgMuted)),
            if (value != null) ...[
              const SizedBox(height: Space.x4),
              SecondaryButton(
                key: const Key('rpe-clear'),
                label: s.ss('rpeClear'),
                onPressed: () => choose(null),
              ),
            ],
          ],
        ),
      );
    },
  );
}
