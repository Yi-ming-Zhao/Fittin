/// What the pages of Me share: a label with its control, a choice in a sheet, a page that
/// loads or could not.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';

/// A label on the left and its control on the right; the control goes under the label when
/// both do not fit on one line.
class ControlRow extends StatelessWidget {
  const ControlRow({super.key, this.icon, required this.label, required this.control});

  final IconData? icon;
  final String label;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Targets.gym),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.x3,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 22, color: t.fgDim),
                  const SizedBox(width: 14),
                ],
                Text(label, style: context.type.body.copyWith(fontWeight: FontWeight.w500)),
              ],
            ),
            control,
          ],
        ),
      ),
    );
  }
}

/// A hairline between the rows of a card.
class RowLine extends StatelessWidget {
  const RowLine({super.key, this.inset = 0});

  final double inset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: inset),
    child: Container(height: hairline(context), color: context.tokens.borderSubtle),
  );
}

/// One of a few choices in a sheet or on a page: a drawing, what it is, what it means, and
/// a mark on the chosen one.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.title,
    this.sub,
    this.leading,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? sub;
  final Widget? leading;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: FittinCard(
        selected: selected,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(Space.x4, 14, Space.x4, 14),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: Space.x4)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: type.heading),
                  if (sub != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      sub!,
                      style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.x3),
            SelectMark(selected: selected),
          ],
        ),
      ),
    );
  }
}

/// A row that is switched on and off, the whole row at a tap.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    this.icon,
    required this.label,
    this.sub,
    required this.value,
    required this.onChanged,
  });

  final IconData? icon;
  final String label;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: SettingsRow(
        icon: icon,
        label: label,
        sub: sub,
        onTap: () => onChanged(!value),
        trailing: ExcludeSemantics(
          child: IgnorePointer(
            child: Switch(value: value, onChanged: onChanged),
          ),
        ),
      ),
    ),
  );
}

/// A round mark: filled with a check when chosen, a hairline ring when not.
class SelectMark extends StatelessWidget {
  const SelectMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedContainer(
      duration: Motion.of(context, Motion.small),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? t.accent : t.accent.withValues(alpha: 0),
        border: Border.all(color: selected ? t.accent : t.border, width: 1.5),
      ),
      child: selected ? Icon(Icons.check_rounded, size: 16, color: t.accentInk) : null,
    );
  }
}

/// Chips on one line that scrolls sideways to the edges of the page.
class ChipLine extends StatelessWidget {
  const ChipLine({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(width: Space.x2),
          child,
        ],
      ],
    ),
  );
}

/// The error of a page: what failed in plain words, and Try again.
class PageFailure extends StatelessWidget {
  const PageFailure({super.key, required this.title, required this.failure, required this.onRetry});

  final String title;
  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FittinCard(
    child: ErrorState(title: title, body: failureText(context.s, failure), onRetry: onRetry),
  );
}

/// Reads something for a page. The core's refusal is an answer here: the page shows it in
/// its own place, not as a passing message. Null when the core cannot be reached, which is
/// shown over everything.
Future<(T?, Failure?)?> readFor<T>(AppState app, Future<T> Function() ask) =>
    app.attempt<(T?, Failure?)>(() async {
      try {
        return (await ask(), null);
      } on CoreFailed catch (error) {
        return (null, error.failure);
      }
    });

/// Opens a page of the app over the shell.
Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

/// The label over a field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x1 + 2),
    child: Text(text, style: context.type.label.copyWith(color: context.tokens.fgDim)),
  );
}

/// What the lifter would lose, before they choose it.
class WarningBox extends StatelessWidget {
  const WarningBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.inner + 2),
        border: Border.all(color: t.warning.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 20, color: t.warning),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Text(text, style: context.type.label.copyWith(color: t.fg, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
