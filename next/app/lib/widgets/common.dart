/// The pieces every screen is made of, built from the design system (`lib/design`).
/// Their names and parameters are those of the alpha, so the screens did not change.
library;

import 'package:fittin_api/fittin_api.dart' show Plates, Weight;
import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../design/design.dart';

/// A screen. With a [Scroll] as its [body] the header (back, title, subtitle, actions)
/// scrolls with the content; any other body gets a compact 56 px bar on top instead.
/// [bottom] is pinned at the bottom over a fade, [dock] as it is.
class Screen extends StatelessWidget {
  const Screen({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.back = true,
    this.actions = const [],
    required this.body,
    this.bottom,
    this.dock,
  });

  final String title;
  final Widget? subtitle;
  final String? eyebrow;
  final bool back;
  final List<Widget> actions;
  final Widget body;
  final Widget? bottom;

  /// Pinned at the bottom as it is, without the fade around [bottom].
  final Widget? dock;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final subtitleStyle = type.label.copyWith(color: t.fgDim, fontFeatures: tabular);
    final trailing = [for (final action in actions) _GlassAction(child: action)];
    final Widget content;
    if (body is Scroll) {
      final header = Padding(
        padding: EdgeInsets.only(top: back ? 0 : Space.x4),
        child: ScreenHeader(
          eyebrow: eyebrow,
          title: title,
          back: back,
          trailing: trailing,
          subtitleWidget: subtitle,
        ),
      );
      content = _HeaderSlot(header: header, child: body);
    } else {
      content = Column(
        children: [
          SizedBox(
            height: 56,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: side - 6),
              child: Row(
                children: [
                  if (back)
                    GlassIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: context.s.t('back'),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.heading,
                          ),
                          if (subtitle != null)
                            DefaultTextStyle(
                              style: subtitleStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              child: subtitle!,
                            ),
                        ],
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
          Expanded(child: body),
        ],
      );
    }
    return PageScaffold.body(
      layout: back ? PageLayout.detail : PageLayout.root,
      body: content,
      bottomBar: dock ?? (bottom == null ? null : _BottomBar(child: bottom!)),
    );
  }
}

/// An action of a scrolling header on a round glass background.
class _GlassAction extends StatelessWidget {
  const _GlassAction({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (child is! IconButton) return child;
    return Padding(
      padding: const EdgeInsets.only(left: Space.x1),
      child: SizedBox.square(
        dimension: Targets.min,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 44,
              child: GlassSurface(
                frosted: false,
                borderRadius: BorderRadius.circular(22),
                child: const SizedBox(),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// The header a [Screen] hands to its [Scroll].
class _HeaderSlot extends InheritedWidget {
  const _HeaderSlot({required this.header, required super.child});

  final Widget header;

  @override
  bool updateShouldNotify(_HeaderSlot oldWidget) => oldWidget.header != header;
}

/// The main button of a screen, pinned at the bottom over a fade of the canvas.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.bg.withValues(alpha: 0), t.bg.withValues(alpha: 0.92)],
          stops: const [0, 0.38],
        ),
      ),
      child: Padding(padding: EdgeInsets.fromLTRB(side, Space.x5, side, Space.x3), child: child),
    );
  }
}

/// The scrolling list of a screen, with the screen's header first.
class Scroll extends StatelessWidget {
  const Scroll({super.key, required this.children, this.controller});

  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final header = context.dependOnInheritedWidgetOfExactType<_HeaderSlot>()?.header;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x8 + ShellInsets.bottomOf(context)),
      children: [?header, ...children],
    );
  }
}

/// A card. [accent] marks the one that needs the lifter now (an open workout, a
/// question): an accent hairline and glow.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.card),
    this.accent = false,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: Space.cardGap),
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final bool accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: FittinCard(padding: padding, selected: accent, glow: accent, onTap: onTap, child: child),
  );
}

/// The main button of a screen; [quiet] for the second one.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.quiet = false,
    this.height = Targets.gym,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool quiet;
  final double height;

  @override
  Widget build(BuildContext context) => quiet
      ? SecondaryButton(label: label, icon: icon, onPressed: onPressed, height: height)
      : PrimaryButton(label: label, icon: icon, onPressed: onPressed, height: height);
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
  Widget build(BuildContext context) =>
      SettingsRow(icon: icon, label: label, value: trailing, onTap: onTap);
}

/// Rows in one card, with hairlines between them.
class LinkGroup extends StatelessWidget {
  const LinkGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.cardGap),
    child: RowGroup(children: children),
  );
}

/// A small label in a hairline pill.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.accent = false, this.icon});

  final String text;
  final bool accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = accent ? t.accent : t.fgDim;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: accent ? t.accentDim : null,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(
          color: accent ? t.accent.withValues(alpha: 0.4) : t.border,
          width: hairline(context),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 15, color: ink),
          if (icon != null && text.isNotEmpty) const SizedBox(width: 4),
          if (text.isNotEmpty)
            Text(
              text,
              style: context.type.label.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
        ],
      ),
    );
  }
}

/// Two or more choices side by side.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FittinSegmented<T>(value: value, options: options, onChanged: onChanged, expand: false),
  );
}

/// A sheet from the bottom with a title and a close button.
Future<T?> showSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext context) builder,
  bool tall = false,
}) => showFittinSheet<T>(context, title: title, builder: builder, tall: tall);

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
    final t = context.tokens;
    final enabled = onTap != null;
    final ink = !enabled
        ? t.fgFaint
        : danger
        ? t.danger
        : t.fg;
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      borderRadius: BorderRadius.circular(Radii.inner),
      semanticLabel: label,
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        child: Row(
          children: [
            Icon(icon, color: !enabled ? t.fgFaint : (danger ? t.danger : t.fgDim), size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: context.type.body.copyWith(fontWeight: FontWeight.w500, color: ink),
              ),
            ),
          ],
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
  final answer = await showFittinSheet<bool>(
    context,
    title: title,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(body, style: context.type.body.copyWith(color: context.tokens.fgDim)),
        const SizedBox(height: Space.x6),
        SecondaryButton(label: yes, danger: true, onPressed: () => Navigator.of(context).pop(true)),
        const SizedBox(height: Space.x3),
        SecondaryButton(label: no, onPressed: () => Navigator.of(context).pop(false)),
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
  return showFittinSheet<PadResult>(
    context,
    title: title,
    builder: (context) => SingleChildScrollView(
      child: NumberPad(
        initial: value == null ? null : number(value),
        decimal: kind == PadKind.weight,
        maxDigits: kind == PadKind.weight ? 4 : 3,
        unit: unit,
        line: line,
        message: message,
        quick: [for (final (v, label) in chips) (label, v)],
        doneLabel: context.s.t('set'),
        onQuick: (v) => Navigator.of(context).pop(PadResult(v)),
        onDone: (text) {
          final parsed = double.tryParse(text);
          Navigator.of(context).pop(
            parsed != null
                ? PadResult(parsed)
                : (allowBlank && text.isEmpty ? PadResult.blank : null),
          );
        },
      ),
    ),
  );
}

/// A small rounded choice.
class SmallChip extends StatelessWidget {
  const SmallChip({super.key, required this.label, required this.onTap, this.on = false});

  final String label;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) => FittinChip(label: label, selected: on, onTap: onTap);
}

// ---- Plates ----

/// The bar seen from the front with its plates.
class PlatesDrawing extends StatelessWidget {
  const PlatesDrawing({super.key, required this.plates});

  final Plates plates;

  @override
  Widget build(BuildContext context) => Semantics(
    label: platesText(context.s, plates),
    child: PlateBar(plates: plates, caption: false),
  );
}

/// The plates of a weight in words and as a drawing, with the sum.
class PlatesFigure extends StatelessWidget {
  const PlatesFigure({super.key, required this.plates, required this.total});

  final Plates plates;
  final Weight total;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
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
        if (plates.bothSides)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: PlatesDrawing(plates: plates),
          ),
        Text(platesText(s, plates), style: type.heading),
        const SizedBox(height: 2),
        Text(
          sum,
          style: type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
        ),
        if (plates.collarEach.value > 0)
          Text(
            s.t('collars', {'w': weightText(plates.collarEach)}),
            style: type.label.copyWith(color: t.fgMuted),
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
    padding: const EdgeInsets.only(bottom: Space.x2),
    child: Text(text, style: context.type.heading),
  );
}

/// Smaller, dimmer text.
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
    style: context.type.label.copyWith(
      fontSize: size,
      height: 1.4,
      fontWeight: FontWeight.w400,
      color: context.tokens.fgDim,
      fontFeatures: tabular,
    ),
  );
}
