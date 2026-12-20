/// The pieces every screen is made of, in the look of the prototype.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../app/theme.dart';
import '../bridge/core.dart';

/// A screen: a phone-wide column in the middle, a bar on top, and something pinned at
/// the bottom when [bottom] is given.
class Screen extends StatelessWidget {
  const Screen({
    super.key,
    required this.title,
    this.subtitle,
    this.back = true,
    this.actions = const [],
    required this.body,
    this.bottom,
    this.dock,
  });

  final String title;
  final Widget? subtitle;
  final bool back;
  final List<Widget> actions;
  final Widget body;
  final Widget? bottom;

  /// Pinned at the bottom as it is, without the bar around [bottom].
  final Widget? dock;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pinned = dock != null || bottom != null;
    return ColoredBox(
      color: p.outer,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: columnWidth),
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: back
                  ? IconButton(
                      tooltip: context.s.t('back'),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
                      onPressed: () => Navigator.of(context).maybePop(),
                    )
                  : null,
              titleSpacing: back ? 0 : 16,
              toolbarHeight: 58,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    DefaultTextStyle(
                      style: TextStyle(
                        fontSize: 13,
                        color: p.tx2,
                        fontWeight: FontWeight.w400,
                        fontFeatures: tabular,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: subtitle!,
                    ),
                ],
              ),
              actions: [...actions, const SizedBox(width: 4)],
            ),
            body: SafeArea(top: false, bottom: !pinned, child: body),
            bottomNavigationBar:
                dock ??
                (bottom == null
                    ? null
                    : Container(
                        decoration: BoxDecoration(
                          color: p.bg,
                          border: Border(top: BorderSide(color: p.line)),
                        ),
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: SafeArea(top: false, child: bottom!),
                      )),
          ),
        ),
      ),
    );
  }
}

/// A list with the padding of every screen.
class Scroll extends StatelessWidget {
  const Scroll({super.key, required this.children, this.controller});

  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => ListView(
    controller: controller,
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 28),
    children: children,
  );
}

/// A rounded card on the second surface.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.accent = false,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final bool accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: accent ? p.acLine : p.line, width: accent ? 1.5 : 1),
    );
    return Padding(
      padding: margin,
      child: Material(
        color: accent ? p.acSoft : p.s1,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// The main button of a screen: wide, tall, amber.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.quiet = false,
    this.height = 56,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool quiet;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = FilledButton.styleFrom(
      minimumSize: Size.fromHeight(height),
      backgroundColor: quiet ? p.s2 : p.ac,
      foregroundColor: quiet ? p.tx : p.acInk,
      textStyle: TextStyle(fontSize: height >= 56 ? 18 : 16, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return FilledButton(
      style: style,
      onPressed: onPressed,
      child: icon == null
          ? text
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24),
                const SizedBox(width: 8),
                Flexible(child: text),
              ],
            ),
    );
  }
}

/// A row that leads to another screen.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.label,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
          child: Row(
            children: [
              Icon(icon, color: p.tx2, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (trailing != null)
                Text(
                  trailing!,
                  style: TextStyle(color: p.tx2, fontFeatures: tabular),
                ),
              Icon(Icons.chevron_right_rounded, color: p.tx2),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rows in one card, with lines between them.
class LinkGroup extends StatelessWidget {
  const LinkGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.accent = false, this.icon});

  final String text;
  final bool accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: accent ? p.acSoft : p.s2,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 16, color: accent ? p.acTx : p.tx2),
          if (icon != null && text.isNotEmpty) const SizedBox(width: 4),
          if (text.isNotEmpty)
            Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: accent ? p.acTx : p.tx2,
              ),
            ),
        ],
      ),
    );
  }
}

/// Two or more choices side by side, the chosen one amber.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (option, label) in options)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Semantics(
                selected: option == value,
                button: true,
                child: Material(
                  color: option == value ? p.ac : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onChanged(option),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44, minWidth: 72),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: option == value ? p.acInk : p.tx2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A sheet from the bottom with a title and a close button.
Future<T?> showSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext context) builder,
  bool tall = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final p = context.palette;
      final height = MediaQuery.sizeOf(context).height;
      final body = Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 6, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.tx),
                    ),
                  ),
                  IconButton(
                    tooltip: context.s.t('close'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                child: builder(context),
              ),
            ),
          ],
        ),
      );
      return tall ? SizedBox(height: height * 0.86, child: body) : body;
    },
  );
}

/// An item of a menu in a sheet.
class MenuItem extends StatelessWidget {
  const MenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = danger ? p.bad : p.tx;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Icon(icon, color: danger ? p.bad : p.tx2, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(fontWeight: FontWeight.w600, color: color),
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

/// A question that needs a yes before something is put away.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  required String no,
}) async {
  final answer = await showSheet<bool>(
    context,
    title: title,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(body, style: const TextStyle(fontSize: 16, height: 1.4)),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.palette.bad,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(yes),
        ),
        const SizedBox(height: 8),
        BigButton(label: no, quiet: true, onPressed: () => Navigator.of(context).pop(false)),
      ],
    ),
  );
  return answer ?? false;
}

// ---- The number pad ----

enum PadKind { weight, reps, seconds }

/// A number typed on big keys. Answers null when the sheet is closed, and
/// [PadResult.blank] when the lifter cleared the number on purpose.
class PadResult {
  const PadResult(this.value);
  static const blank = PadResult(null);
  final double? value;
}

Future<PadResult?> showPad(
  BuildContext context, {
  required PadKind kind,
  required String title,
  String? line,
  String? message,
  double? value,
  String unit = '',
  List<(double, String)> chips = const [],
  bool allowBlank = false,
}) {
  return showSheet<PadResult>(
    context,
    title: title,
    builder: (context) => _Pad(
      kind: kind,
      line: line,
      message: message,
      start: value,
      unit: unit,
      chips: chips,
      allowBlank: allowBlank,
    ),
  );
}

class _Pad extends StatefulWidget {
  const _Pad({
    required this.kind,
    required this.line,
    required this.message,
    required this.start,
    required this.unit,
    required this.chips,
    required this.allowBlank,
  });

  final PadKind kind;
  final String? line;
  final String? message;
  final double? start;
  final String unit;
  final List<(double, String)> chips;
  final bool allowBlank;

  @override
  State<_Pad> createState() => _PadState();
}

class _PadState extends State<_Pad> {
  late String _buffer = widget.start == null ? '' : number(widget.start!);

  /// The first key replaces what was there.
  bool _fresh = true;

  void _key(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      var text = _fresh ? '' : _buffer;
      if (key == 'del') {
        text = (_fresh ? _buffer : text);
        text = text.isEmpty ? '' : text.substring(0, text.length - 1);
      } else if (key == '.') {
        if (widget.kind == PadKind.weight && !text.contains('.')) {
          text = '${text.isEmpty ? '0' : text}.';
        }
      } else {
        final next = text == '0' ? key : text + key;
        final parts = next.split('.');
        final whole = parts[0].length <= 4;
        final decimals = parts.length < 2 || parts[1].length <= 2;
        final short = widget.kind == PadKind.weight || next.length <= 3;
        if (whole && decimals && short) text = next;
      }
      _buffer = text;
      _fresh = false;
    });
  }

  void _ok([double? chip]) {
    if (chip != null) {
      Navigator.of(context).pop(PadResult(chip));
      return;
    }
    final value = double.tryParse(_buffer);
    if (value == null) {
      Navigator.of(context).pop(widget.allowBlank && _buffer.isEmpty ? PadResult.blank : null);
      return;
    }
    Navigator.of(context).pop(PadResult(value));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final compact = MediaQuery.sizeOf(context).height < 700;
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
      if (widget.kind == PadKind.weight) '.' else '',
      '0',
      'del',
    ];
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.message != null)
            Text(
              widget.message!,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.acTx),
            ),
          if (widget.line != null)
            Text(widget.line!, style: TextStyle(fontSize: 13.5, color: p.tx2)),
          SizedBox(
            height: compact ? 64 : 76,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _buffer.isEmpty ? '0' : _buffer,
                    key: const Key('pad-value'),
                    style: TextStyle(
                      fontSize: compact ? 46 : 56,
                      fontWeight: FontWeight.w800,
                      color: _buffer.isEmpty ? p.tx3 : p.tx,
                      fontFeatures: tabular,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.unit,
                  style: TextStyle(fontSize: 18, color: p.tx2, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (widget.chips.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (value, label) in widget.chips)
                    SmallChip(label: label, onTap: () => _ok(value)),
                ],
              ),
            ),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: compact ? 2.6 : 2.2,
            children: [
              for (final key in keys)
                key.isEmpty
                    ? const SizedBox.shrink()
                    : Material(
                        color: p.s2,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _key(key),
                          child: Center(
                            child: key == 'del'
                                ? Icon(
                                    Icons.backspace_outlined,
                                    semanticLabel: s.t('delete'),
                                    color: p.tx,
                                  )
                                : Text(
                                    key,
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w600,
                                      color: p.tx,
                                    ),
                                  ),
                          ),
                        ),
                      ),
            ],
          ),
          const SizedBox(height: 10),
          BigButton(label: s.t('set'), onPressed: _ok),
        ],
      ),
    );
  }
}

/// A small rounded choice.
class SmallChip extends StatelessWidget {
  const SmallChip({super.key, required this.label, required this.onTap, this.on = false});

  final String label;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? p.ac : p.s2,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: on ? p.acInk : p.tx,
                fontFeatures: tabular,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---- Plates ----

/// The bar seen from the front: the sleeve with its plates, heaviest inside.
class PlatesDrawing extends StatelessWidget {
  const PlatesDrawing({super.key, required this.plates});

  final Plates plates;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: platesText(context.s, plates),
      child: SizedBox(
        height: 100,
        width: double.infinity,
        child: CustomPaint(
          painter: _PlatesPainter(plates, bar: p.tx3, plate: p.tx),
        ),
      ),
    );
  }
}

class _PlatesPainter extends CustomPainter {
  _PlatesPainter(this.plates, {required this.bar, required this.plate});

  final Plates plates;
  final Color bar, plate;

  @override
  void paint(Canvas canvas, Size size) {
    final barPaint = Paint()..color = bar;
    final platePaint = Paint()..color = plate;
    final mid = size.height / 2;
    final kg = isKg(plates.bar.unit);
    final biggest = kg ? 25.0 : 45.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, mid - 4, 52, 8), const Radius.circular(2)),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(52, mid - 14, 7, 28), const Radius.circular(1.5)),
      barPaint,
    );
    var x = 64.0;
    final rects = <Rect>[];
    for (final count in plates.perSide) {
      final share = math.sqrt((count.plate.value / biggest).clamp(0.02, 1.2));
      final height = (26 + 58 * share).clamp(20.0, 90.0);
      final width = (4 + 11 * share).clamp(4.0, 16.0);
      for (var i = 0; i < count.count && x < size.width - 20; i++) {
        rects.add(Rect.fromLTWH(x, mid - height / 2, width, height));
        x += width + 2;
      }
    }
    final end = math.max(x + 18, 150.0).clamp(0.0, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(59, mid - 5, end - 59, 10), const Radius.circular(2)),
      barPaint,
    );
    for (final rect in rects) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(1.5)), platePaint);
    }
  }

  @override
  bool shouldRepaint(_PlatesPainter old) =>
      old.plates != plates || old.bar != bar || old.plate != plate;
}

/// The plates of a weight in words and as a drawing, with the sum.
class PlatesFigure extends StatelessWidget {
  const PlatesFigure({super.key, required this.plates, required this.total});

  final Plates plates;
  final Weight total;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final side = Weight(value: sideTotal(plates), unit: plates.bar.unit);
    final sum = plates.perSide.isEmpty
        ? s.t('emptyBar')
        : s.t(plates.bothSides ? 'barSum' : 'oneSum', {
            'bar': weightText(plates.bar),
            'side': weightText(side),
            'w': weightText(total),
          });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plates.bothSides) PlatesDrawing(plates: plates),
        Text(
          platesText(s, plates),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.tx),
        ),
        Text(
          sum,
          style: TextStyle(fontSize: 14, color: p.tx2, fontFeatures: tabular),
        ),
        if (plates.collarEach.value > 0)
          Text(
            s.t('collars', {'w': weightText(plates.collarEach)}),
            style: TextStyle(fontSize: 14, color: p.tx2),
          ),
      ],
    );
  }
}

/// A small heading inside a card.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
  );
}

/// Smaller grey text.
class Muted extends StatelessWidget {
  const Muted(this.text, {super.key, this.size = 13.5, this.maxLines});

  final String text;
  final double size;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: TextStyle(fontSize: size, color: context.palette.tx2, fontFeatures: tabular),
  );
}
