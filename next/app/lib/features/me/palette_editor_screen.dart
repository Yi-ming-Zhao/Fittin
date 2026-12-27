/// A palette of the lifter's own (1.6 custom palette editor): a name, dark or light, the
/// fonts of one of the app's palettes, and eleven colours. The page itself wears the
/// palette while it is edited, and the core says at once what cannot be read, with the
/// nearest colour that can.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/ids.dart';
import '../../app/look.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'color_sheet.dart';
import 'look_widgets.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

/// A new palette that looks like [theme] and passes the checks. In some palettes of the app
/// the first colours of the charts are close to each other, so strength and cardio are the
/// first two that are far enough apart.
Future<Palette> startFrom(Core core, Strings s, FittinTheme theme, String name) async {
  final id = 'user-palette:${newId()}';
  Palette made(Color strength, Color cardio) {
    final colors = {
      'background': theme.bg,
      'surface': theme.surfaceSolid,
      'foreground': theme.fg,
      'mutedForeground': theme.fgMuted,
      'accent': theme.accent,
      'accentInk': theme.accentInk,
      'strength': strength,
      'cardio': cardio,
      'success': theme.success,
      'warning': theme.warning,
      'danger': theme.danger,
    };
    return Palette(
      id: id,
      name: s.ms('myCopy', {'name': name}),
      base: theme.paletteId.storageKey,
      dark: theme.isDark,
      colors: [
        for (final (part, role) in paletteRoles)
          PaletteColor(part: part, color: colorToHex(colors[role]!)),
      ],
    );
  }

  final series = theme.chartSeries;
  for (final (i, strength) in series.indexed) {
    for (final cardio in series.skip(i + 1)) {
      final palette = made(strength, cardio);
      final checks = await core.checkPalette(palette);
      if (checks.every((check) => check.passes)) return palette;
    }
  }
  return made(series[0], series[1]);
}

class PaletteEditorScreen extends StatefulWidget {
  const PaletteEditorScreen({super.key, required this.start, this.saved = false});

  final Palette start;

  /// It is there already, and is changed.
  final bool saved;

  @override
  State<PaletteEditorScreen> createState() => _PaletteEditorScreenState();
}

class _PaletteEditorScreenState extends State<PaletteEditorScreen> {
  late Palette _palette = widget.start;
  late final _name = TextEditingController(text: widget.start.name);
  final _checks = ValueNotifier<List<PaletteCheck>>(const []);
  int _asked = 0;
  late FittinTheme _theme = _draw(widget.start);

  static FittinTheme _draw(Palette palette) => themeFromCustomPalette(drawnPalette(palette));

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _name.dispose();
    _checks.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final app = context.appRead;
    final asked = ++_asked;
    final checks = await app.attempt(() => app.core.checkPalette(_palette));
    if (checks != null && mounted && asked == _asked) _checks.value = checks;
  }

  void _set(Palette palette) {
    setState(() {
      _palette = palette;
      _theme = _draw(palette);
    });
    _check();
  }

  String _colorOf(PalettePart part) =>
      _palette.colors.firstWhere((color) => color.part == part).color;

  void _paint(PalettePart part, String color) => _set(
    _palette.copyWith(
      colors: [
        for (final one in _palette.colors)
          one.part == part ? PaletteColor(part: part, color: color) : one,
      ],
    ),
  );

  Future<void> _save() async {
    final app = context.appRead;
    final done = await app.change(() async {
      await app.core.savePalette(_palette);
      return app.core.setPalette(_palette.id);
    });
    if (!done || !mounted) return;
    app.design.adoptSettings(app.settings!);
    Navigator.of(context).pop();
  }

  Future<void> _chooseBase() async {
    final picked = await showFittinSheet<String>(
      context,
      title: context.appRead.s.ms('fonts'),
      builder: (context) => _Fonts(chosen: _palette.base),
    );
    if (picked != null && mounted) _set(_palette.copyWith(base: picked));
  }

  Future<void> _open(PalettePart part) => showColorSheet(
    context,
    title: context.appRead.s.ms('c_${roleOf(part)}'),
    color: parseHexColor(_colorOf(part)),
    checks: _checks,
    about: (check) => _isAbout(check, part),
    onChanged: (color) => _paint(part, colorToHex(color)),
  );

  /// Whether a colour takes part in a check.
  static bool _isAbout(PaletteCheck check, PalettePart part) => switch (check.rule) {
    PaletteRuleReadable(:final text, on: final ground) => text == part || ground == part,
    PaletteRuleApart() => part is PalettePartStrength || part is PalettePartCardio,
    PaletteRuleHue(part: final one) => one == part,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    // The page wears what is being made.
    return DesignScope(
      data: DesignData(
        tokens: _theme,
        language: design.language,
        glassOpacity: design.glassOpacity,
        controller: design.controller,
      ),
      child: ValueListenableBuilder(
        valueListenable: _checks,
        builder: (context, checks, _) => _page(context, checks),
      ),
    );
  }

  Widget _page(BuildContext context, List<PaletteCheck> checks) {
    final s = context.s;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final wrong = [
      for (final check in checks)
        if (!check.passes) check,
    ];
    return Theme(
      data: buildMaterialTheme(context.tokens, context.type),
      child: PageScaffold(
        layout: PageLayout.detail,
        bottomBar: Padding(
          padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3),
          child: PrimaryButton(
            key: const Key('palette-save'),
            label: s.ms(wrong.isEmpty ? 'savePalette' : 'fixFirst'),
            onPressed: wrong.isEmpty && checks.isNotEmpty ? _save : null,
          ),
        ),
        children: [
          ScreenHeader(
            back: true,
            eyebrow: s.ms('appearance'),
            title: s.ms(widget.saved ? 'editPaletteTitle' : 'newPalette'),
            bottom: Space.x5,
          ),
          const _Preview(),
          const SizedBox(height: Space.x5),
          if (wrong.isNotEmpty) ...[
            _Wrong(checks: wrong, onFix: (fix) => _paint(fix.part, fix.color)),
            const SizedBox(height: Space.x5),
          ],
          _Colors(palette: _palette, wrong: _wrongParts(wrong), onOpen: _open),
          const SizedBox(height: Space.x5),
          FieldLabel(s.ms('nameHint')),
          TextField(
            key: const Key('palette-name'),
            controller: _name,
            maxLength: 48,
            style: context.type.body,
            decoration: const InputDecoration(counterText: ''),
            onChanged: (name) => _set(_palette.copyWith(name: name)),
          ),
          const SizedBox(height: Space.x3),
          FittinCard(
            padding: const EdgeInsets.symmetric(horizontal: Space.x4),
            child: Column(
              children: [
                ControlRow(
                  label: s.ms('ground'),
                  control: FittinSegmented<bool>(
                    key: const Key('palette-dark'),
                    value: _palette.dark,
                    options: [(true, s.ms('dark')), (false, s.ms('light'))],
                    expand: false,
                    onChanged: (dark) => _set(_palette.copyWith(dark: dark)),
                  ),
                ),
                const RowLine(),
                Pressable(
                  key: const Key('palette-base'),
                  onTap: _chooseBase,
                  pressedScale: 1,
                  semanticLabel: '${s.ms('fonts')}, ${s.t('palette_${_palette.base}')}',
                  excludeChildSemantics: true,
                  child: SizedBox(
                    height: Targets.gym,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.ms('fonts'),
                            style: context.type.body.copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text('Aa 142.5', style: context.type.title.copyWith(fontSize: 20)),
                        const SizedBox(width: Space.x2),
                        Icon(Icons.chevron_right_rounded, size: 22, color: context.tokens.fgFaint),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The colours to mark: the ones a check is about, or the ones that would be changed.
  Set<PalettePart> _wrongParts(List<PaletteCheck> wrong) => {
    for (final check in wrong)
      ...switch (check.rule) {
        PaletteRuleReadable(:final text) => {text},
        PaletteRuleApart() => {const PalettePartStrength(), const PalettePartCardio()},
        PaletteRuleHue(:final part) => {part},
        _ => const <PalettePart>{},
      },
  };
}

/// A piece of Today in the new colours: the ground, a card, a number, the button, the
/// signals.
class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: FittinCard(
          glow: true,
          highlight: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Eyebrow(s.ms('demoEyebrow')),
              const SizedBox(height: 6),
              Text(s.ms('demoDay'), style: type.title),
              const SizedBox(height: Space.x3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(child: BigNum('142.5', unit: 'kg')),
                  for (final (i, color) in [
                    t.chartSeries[0],
                    t.chartSeries[1],
                    t.success,
                    t.warning,
                    t.danger,
                  ].indexed)
                    Container(
                      width: 14,
                      height: 18.0 + (i * 13 % 23),
                      margin: const EdgeInsets.only(left: 6),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.x4),
              Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(22)),
                child: Text(
                  s.ms('demoButton'),
                  style: type.body.copyWith(color: t.accentInk, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What cannot be read well, in words, each with the colour that would do.
class _Wrong extends StatelessWidget {
  const _Wrong({required this.checks, required this.onFix});

  final List<PaletteCheck> checks;
  final ValueChanged<PaletteColor> onFix;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FittinCard(
      key: const Key('palette-wrong'),
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x1, Space.x2, Space.x1),
      child: Column(
        children: [
          for (final (i, check) in checks.indexed) ...[
            if (i > 0) const RowLine(),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Targets.gym),
              child: Row(
                children: [
                  Icon(Icons.visibility_off_outlined, size: 20, color: t.warning),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.x2),
                      child: Text(checkText(context.s, check), style: context.type.label),
                    ),
                  ),
                  if (check.fix case final fix?)
                    TextAction(
                      key: Key('fix-$i'),
                      label: context.s.ms('fixIt'),
                      accent: true,
                      onPressed: () => onFix(fix),
                    )
                  else
                    const SizedBox(width: Space.x2),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Text cannot be read well on cards: 2.1, needs 4.5."
String checkText(Strings s, PaletteCheck check) => switch (check.rule) {
  PaletteRuleApart() => s.ms('wrongApart'),
  PaletteRuleHue(:final part) => s.ms('wrongHue', {'part': s.ms('c_${roleOf(part)}')}),
  PaletteRuleReadable(:final text, on: final ground) => s.ms('wrongReadable', {
    'text': s.ms('c_${roleOf(text)}'),
    'on': s.ms('on_${roleOf(ground)}'),
    // Never rounded up to the number it does not reach.
    'n': ((check.found * 10).floor() / 10).toStringAsFixed(1),
    'needed': check.needed.toStringAsFixed(1),
  }),
  _ => s.ms('wrongName'),
};

/// The eleven colours, each to be tapped.
class _Colors extends StatelessWidget {
  const _Colors({required this.palette, required this.wrong, required this.onOpen});

  final Palette palette;
  final Set<PalettePart> wrong;
  final ValueChanged<PalettePart> onOpen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      padding: const EdgeInsets.fromLTRB(Space.x2, Space.x4, Space.x2, Space.x2),
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth / (box.maxWidth < 300 ? 3 : 4);
          return Wrap(
            runSpacing: Space.x2,
            children: [
              for (final PaletteColor(:part, :color) in palette.colors)
                SizedBox(
                  width: width,
                  child: Pressable(
                    key: Key('color-${roleOf(part)}'),
                    onTap: () => onOpen(part),
                    borderRadius: BorderRadius.circular(Radii.inner),
                    semanticLabel: '${s.ms('c_${roleOf(part)}')}, $color',
                    excludeChildSemantics: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.x1),
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: parseHexColor(color),
                                  border: Border.all(color: t.borderHi, width: hairline(context)),
                                ),
                              ),
                              if (wrong.contains(part))
                                Positioned(
                                  right: -4,
                                  top: -4,
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: t.surfaceSolid,
                                      border: Border.all(color: t.warning),
                                    ),
                                    child: Icon(
                                      Icons.priority_high_rounded,
                                      size: 13,
                                      color: t.warning,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 34 * MediaQuery.textScalerOf(context).scale(1),
                            child: Text(
                              s.ms('c_${roleOf(part)}'),
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: type.label.copyWith(color: t.fgDim, height: 1.25),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The fonts of the app's palettes, each shown in itself.
class _Fonts extends StatelessWidget {
  const _Fonts({required this.chosen});

  final String chosen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final look in builtInLooks(s)) ...[
            ChoiceTile(
              key: Key('font-${look.key}'),
              title: look.name,
              selected: look.key == chosen,
              leading: SizedBox(
                width: 116,
                child: MediaQuery.withNoTextScaling(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Aa ',
                          style: FittinType.of(
                            look.theme,
                            language: 'en',
                          ).title.copyWith(color: t.fg),
                        ),
                        TextSpan(
                          text: '142.5',
                          style: FittinType.of(
                            look.theme,
                            language: 'en',
                          ).numberAt(22).copyWith(color: t.fg),
                        ),
                      ],
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              onTap: () => Navigator.of(context).pop(look.key),
            ),
            const SizedBox(height: Space.x2),
          ],
        ],
      ),
    );
  }
}
