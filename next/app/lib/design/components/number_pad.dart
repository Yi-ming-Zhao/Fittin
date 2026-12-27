/// A number typed on big keys, in a sheet: the value in the hero size at the top, a
/// unit toggle, quick values (last time, the aim, ± a step), 3 × 4 keys of 64 px and the
/// button that sets it.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import 'big_num.dart';
import 'chip.dart';
import 'pressable.dart';
import 'primary_button.dart';
import 'segmented.dart';

/// What a quick value chip sets.
typedef QuickValue = (String label, double value);

class NumberPad extends StatefulWidget {
  const NumberPad({
    super.key,
    this.initial,
    this.decimal = true,
    this.maxDigits = 4,
    this.unit = '',
    this.units = const [],
    this.onUnit,
    this.quick = const [],
    this.message,
    this.line,
    required this.doneLabel,
    required this.onDone,
    this.onQuick,
    this.onTyped,
    this.answers,
  });

  /// What it shows first; the first key replaces it.
  final String? initial;
  final bool decimal;

  /// Digits before the point.
  final int maxDigits;
  final String unit;

  /// When given (e.g. kg and lb), a toggle beside the value.
  final List<String> units;
  final ValueChanged<String>? onUnit;
  final List<QuickValue> quick;

  /// A line in the accent above the value (e.g. "Below the aim").
  final String? message;

  /// A quiet line above the value (e.g. "Aim 102.5 × 5").
  final String? line;
  final String doneLabel;

  /// The typed text ("" when cleared).
  final ValueChanged<String> onDone;

  /// A quick value is chosen: done at once with it. Defaults to [onDone] with its text.
  final ValueChanged<double>? onQuick;

  /// A key was tapped.
  final VoidCallback? onTyped;

  /// In place of the button, when [message] asks something about the number.
  final Widget? answers;

  @override
  State<NumberPad> createState() => _NumberPadState();
}

class _NumberPadState extends State<NumberPad> {
  late String _buffer = widget.initial ?? '';
  bool _fresh = true;

  void _key(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      var text = _fresh ? '' : _buffer;
      if (key == 'del') {
        text = _fresh ? _buffer : text;
        text = text.isEmpty ? '' : text.substring(0, text.length - 1);
      } else if (key == '.') {
        if (widget.decimal && !text.contains('.')) text = '${text.isEmpty ? '0' : text}.';
      } else {
        final next = text == '0' ? key : text + key;
        final parts = next.split('.');
        final whole = parts[0].length <= widget.maxDigits;
        final decimals = parts.length < 2 || parts[1].length <= 2;
        if (whole && decimals) text = next;
      }
      _buffer = text;
      _fresh = false;
    });
    widget.onTyped?.call();
  }

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final compact = MediaQuery.sizeOf(context).height < 700;
    final keyHeight = compact ? 52.0 : 64.0;
    final keys = [
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      if (widget.decimal) '.' else '',
      '0',
      'del',
    ];
    final empty = _buffer.isEmpty;
    final value = SizedBox(
      height: compact ? 72 : 92,
      child: Center(
        child: Semantics(
          liveRegion: true,
          child: KeyedSubtree(
            key: const Key('pad-value'),
            child: BigNum(
              empty ? '0' : _buffer,
              unit: widget.units.isEmpty ? widget.unit : null,
              size: NumSize.hero,
              color: empty ? t.fgFaint : null,
              align: Alignment.center,
            ),
          ),
        ),
      ),
    );
    final toggle = widget.units.length < 2
        ? null
        : SizedBox(
            width: (compact ? 52.0 : 64.0) * widget.units.length + 8,
            child: FittinSegmented<String>(
              value: widget.unit,
              options: [for (final unit in widget.units) (unit, unit)],
              onChanged: widget.onUnit,
            ),
          );
    final chips = [
      for (final (label, value) in widget.quick)
        FittinChip(
          label: label,
          number: true,
          onTap: () =>
              widget.onQuick != null ? widget.onQuick!(value) : widget.onDone(_plain(value)),
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.message != null)
          Text(
            widget.message!,
            textAlign: TextAlign.center,
            style: type.label.copyWith(color: t.accent, fontWeight: FontWeight.w600),
          ),
        if (widget.line != null)
          Text(
            widget.line!,
            textAlign: TextAlign.center,
            style: type.label.copyWith(color: t.fgMuted),
          ),
        // On a low screen the unit stands beside the value, so every key stays in sight.
        if (compact && toggle != null)
          Row(
            children: [
              Expanded(child: value),
              const SizedBox(width: Space.x2),
              toggle,
            ],
          )
        else ...[
          value,
          if (toggle != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x2),
              child: Center(child: toggle),
            ),
        ],
        if (widget.quick.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x2),
            child: compact
                // One line that scrolls when it does not fit.
                ? Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: Space.x2,
                        mainAxisSize: MainAxisSize.min,
                        children: chips,
                      ),
                    ),
                  )
                : Wrap(alignment: WrapAlignment.center, spacing: Space.x2, children: chips),
          ),
        for (var row = 0; row < 4; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x2),
            child: Row(
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) const SizedBox(width: Space.x2),
                  Expanded(
                    child: SizedBox(
                      height: keyHeight,
                      child: _Key(
                        label: keys[row * 3 + col],
                        deleteLabel: s.t('delete'),
                        onTap: keys[row * 3 + col].isEmpty ? null : () => _key(keys[row * 3 + col]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: Space.x1),
        widget.answers ??
            PrimaryButton(label: widget.doneLabel, onPressed: () => widget.onDone(_buffer)),
      ],
    );
  }

  static String _plain(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.deleteLabel, this.onTap});

  final String label;
  final String deleteLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return const SizedBox.expand();
    final t = context.tokens;
    final type = context.type;
    return Pressable(
      onTap: onTap,
      pressedScale: 0.96,
      borderRadius: BorderRadius.circular(16),
      semanticLabel: label == 'del' ? deleteLabel : label,
      excludeChildSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.fg.withValues(alpha: t.isDark ? 0.055 : 0.045),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: label == 'del'
              ? Icon(Icons.backspace_outlined, size: 24, color: t.fgDim)
              : Text(
                  label,
                  style: type.numberAt(28, weight: FontWeight.w500, color: t.fg),
                ),
        ),
      ),
    );
  }
}

/// Digit keys that stay docked under a form and type into its active field: digits, point
/// and 0 on the left; delete and one tall accent key (Next) on the right.
class NumberKeys extends StatelessWidget {
  const NumberKeys({
    super.key,
    required this.onKey,
    required this.action,
    required this.onAction,
    this.actionIcon,
    this.actionKey,
  });

  /// A digit, `.` or `del`.
  final ValueChanged<String> onKey;
  final String action;
  final IconData? actionIcon;
  final Key? actionKey;
  final VoidCallback? onAction;

  /// [text] after [key]: at most [maxDigits] digits and two decimals. The first key after
  /// a field became active ([fresh]) replaces what it held.
  static String type(String text, String key, {bool fresh = false, int maxDigits = 4}) {
    if (key == 'del') return text.isEmpty ? text : text.substring(0, text.length - 1);
    final now = fresh ? '' : text;
    if (key == '.') return now.contains('.') ? now : '${now.isEmpty ? '0' : now}.';
    final next = now == '0' ? key : now + key;
    final parts = next.split('.');
    return parts[0].length > maxDigits || (parts.length > 1 && parts[1].length > 2) ? now : next;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final deleteLabel = Strings(context.design.language).t('delete');
    final height = MediaQuery.sizeOf(context).height < 700 ? 48.0 : 60.0;
    void tap(String key) {
      HapticFeedback.selectionClick();
      onKey(key);
    }

    Widget cell(String key) => SizedBox(
      height: height,
      child: _Key(label: key, deleteLabel: deleteLabel, onTap: () => tap(key)),
    );
    Widget row(List<Widget> cells) => Padding(
      padding: const EdgeInsets.only(top: Space.x2),
      child: Row(children: cells),
    );
    const gap = SizedBox(width: Space.x2);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (final digits in ['123', '456', '789'])
                row([
                  for (var i = 0; i < 3; i++) ...[if (i > 0) gap, Expanded(child: cell(digits[i]))],
                ]),
              row([Expanded(child: cell('.')), gap, Expanded(flex: 2, child: cell('0'))]),
            ],
          ),
        ),
        gap,
        SizedBox(
          width: 72,
          child: Column(
            children: [
              row([Expanded(child: cell('del'))]),
              const SizedBox(height: Space.x2),
              Pressable(
                key: actionKey,
                onTap: onAction,
                haptic: Haptic.light,
                overlay: false,
                pressedScale: 0.97,
                semanticLabel: action,
                excludeChildSemantics: true,
                builder: (context, pressed) => Container(
                  width: double.infinity,
                  height: height * 3 + Space.x2 * 2,
                  padding: const EdgeInsets.symmetric(horizontal: Space.x1),
                  decoration: BoxDecoration(
                    color: pressed ? t.accentPressed : t.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (actionIcon != null) ...[
                        Icon(actionIcon, size: 24, color: t.accentInk),
                        const SizedBox(height: Space.x2),
                      ],
                      Text(
                        action,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.label.copyWith(
                          color: t.accentInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
