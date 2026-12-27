/// How the app looks (1.6 "Appearance" and "Palette library" on one page): every palette
/// side by side, the lifter's own, and how much the glass covers.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/look.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'look_widgets.dart';
import 'me_strings.dart';
import 'me_widgets.dart';
import 'palette_editor_screen.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  Future<void> _new(BuildContext context) async {
    final app = context.appRead;
    final design = context.design;
    final name = paletteName(context);
    final start = await app.attempt(() => startFrom(app.core, app.s, design.tokens, name));
    if (start == null || !context.mounted) return;
    await openPage<void>(context, PaletteEditorScreen(start: start));
  }

  Future<void> _delete(BuildContext context, Palette palette) async {
    final app = context.appRead;
    final chosen = app.settings?.palette == palette.id;
    final done = await app.change(() => app.core.deletePalette(palette.id));
    if (!done) return;
    app.design.adoptSettings(app.settings!);
    app.say(
      app.s.ms('paletteDeleted', {'name': palette.name}),
      action: app.s.t('undo'),
      onAction: () async {
        await app.change(() => app.core.savePalette(palette));
        if (chosen) await app.change(() => app.core.setPalette(palette.id));
        app.design.adoptSettings(app.settings!);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final own = ownLooks(app.design);
    final key = context.tokens.key;
    final chosen = app.settings?.palettes.where((palette) => palette.id == key).firstOrNull;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: s.ms('hubEyebrow'), title: s.ms('appearance')),
        PaletteGrid(looks: builtInLooks(s)),
        SectionLabel(s.ms('myPalettes')),
        PaletteGrid(
          looks: own,
          last: _NewTile(onTap: () => _new(context)),
        ),
        if (chosen != null) ...[
          const SizedBox(height: Space.x4),
          RowGroup(
            children: [
              SettingsRow(
                key: const Key('palette-edit'),
                icon: Icons.tune_rounded,
                label: s.ms('editPalette', {'name': chosen.name}),
                onTap: () =>
                    openPage<void>(context, PaletteEditorScreen(start: chosen, saved: true)),
              ),
              SettingsRow(
                key: const Key('palette-delete'),
                icon: Icons.delete_outline_rounded,
                label: s.ms('deletePalette'),
                danger: true,
                chevron: false,
                onTap: () => _delete(context, chosen),
              ),
            ],
          ),
        ],
        SectionLabel(s.t('glassOpacity')),
        const _GlassCard(),
      ],
    );
  }
}

/// The same shape as a palette, empty: a new one starts from the one in use.
class _NewTile extends StatelessWidget {
  const _NewTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return Pressable(
      key: const Key('palette-new'),
      onTap: onTap,
      pressedScale: 0.97,
      borderRadius: BorderRadius.circular(Radii.card),
      semanticLabel: s.ms('newPalette'),
      excludeChildSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: t.border, width: hairline(context)),
            ),
            child: Icon(Icons.add_rounded, size: 28, color: t.fgDim),
          ),
          const SizedBox(height: Space.x2),
          Text(s.ms('newPalette'), style: context.type.label.copyWith(color: t.fgDim)),
        ],
      ),
    );
  }
}

/// The slider, over a piece of the app with real glass on it: what it does is seen while it
/// moves.
class _GlassCard extends StatelessWidget {
  const _GlassCard();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final type = context.type;
    final design = context.design;
    return FittinCard(
      padding: const EdgeInsets.all(Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.inner),
              child: SizedBox(
                height: 132,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x4, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (name, weight) in [
                              (s.ms('demoSquat'), '150'),
                              (s.ms('demoBench'), '97.5'),
                              (s.ms('demoDeadlift'), '180'),
                              (s.ms('demoPress'), '62.5'),
                            ])
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        name,
                                        maxLines: 1,
                                        textScaler: TextScaler.noScaling,
                                        style: type.heading,
                                      ),
                                    ),
                                    Text(
                                      weight,
                                      textScaler: TextScaler.noScaling,
                                      style: type.numInline.copyWith(color: t.accent),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: Space.x3,
                      right: Space.x3,
                      bottom: Space.x3,
                      height: 52,
                      child: GlassSurface(
                        floating: true,
                        borderRadius: BorderRadius.circular(26),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (final (i, icon) in const [
                              Icons.play_arrow_rounded,
                              Icons.layers_rounded,
                              Icons.trending_up_rounded,
                              Icons.person_outline_rounded,
                            ].indexed)
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == 0 ? t.accent : null,
                                ),
                                child: Icon(icon, size: 20, color: i == 0 ? t.accentInk : t.fgDim),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: Targets.min,
                  child: MergeSemantics(
                    child: Semantics(
                      label: s.t('glassOpacity'),
                      child: Slider(
                        key: const Key('glass-opacity'),
                        value: design.glassOpacity,
                        min: Glass.minOpacity,
                        max: Glass.maxOpacity,
                        semanticFormatterCallback: (value) => '${(value * 100).round()}%',
                        onChanged: (value) => app.design.setGlassOpacity(value, done: false),
                        onChangeEnd: app.design.setGlassOpacity,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(s.ms('glassClear'), style: type.label.copyWith(color: t.fgMuted)),
                    const Spacer(),
                    Text(s.ms('glassSolid'), style: type.label.copyWith(color: t.fgMuted)),
                  ],
                ),
                const SizedBox(height: Space.x2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
