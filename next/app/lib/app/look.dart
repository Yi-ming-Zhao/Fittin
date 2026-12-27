/// Between the look the core keeps and the look the design draws: which palette and glass
/// the lifter chose, and the palettes they made.
library;

import 'package:material_ui/material_ui.dart' show Brightness;

import '../bridge/core.dart';
import '../design/design.dart';

/// The core's word for each colour, and the role the design (and 1.x) calls it.
const paletteRoles = <(PalettePart, String)>[
  (PalettePartBackground(), 'background'),
  (PalettePartSurface(), 'surface'),
  (PalettePartForeground(), 'foreground'),
  (PalettePartMutedForeground(), 'mutedForeground'),
  (PalettePartAccent(), 'accent'),
  (PalettePartAccentInk(), 'accentInk'),
  (PalettePartStrength(), 'strength'),
  (PalettePartCardio(), 'cardio'),
  (PalettePartSuccess(), 'success'),
  (PalettePartWarning(), 'warning'),
  (PalettePartDanger(), 'danger'),
];

String roleOf(PalettePart part) => paletteRoles.firstWhere((role) => role.$1 == part).$2;

/// The palette as the design draws it. Throws a [FormatException] when a colour is missing.
CustomThemePalette drawnPalette(Palette palette) => CustomThemePalette(
  id: palette.id,
  name: palette.name,
  brightness: palette.dark ? Brightness.dark : Brightness.light,
  basePaletteKey: palette.base,
  colors: {for (final color in palette.colors) roleOf(color.part): color.color},
);

/// The palette as the core keeps it.
Palette keptPalette(CustomThemePalette palette) => Palette(
  id: palette.id,
  name: palette.name,
  base: palette.basePaletteKey,
  dark: palette.brightness == Brightness.dark,
  colors: [
    for (final (part, role) in paletteRoles) PaletteColor(part: part, color: palette.colors[role]!),
  ],
);

extension AdoptSettings on DesignController {
  void adoptSettings(Settings settings) => adopt(
    palette: settings.palette,
    glass: settings.glass,
    customs: [for (final palette in settings.palettes) drawnPalette(palette)],
  );
}
