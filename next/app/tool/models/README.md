# The 3D equipment

The bar, the plates, the collar and the dumbbells of the app are models, built in Blender by the
scripts here from the measures of the real equipment of IPF meets. The app does not show 3D: every
part is rendered once with an orthographic camera, and Flutter puts the pictures together for any
load (`lib/design/components/plate_bar.dart`). With such a camera a plate that moves along the bar
only moves on the screen, so the picture is exact.

| File | What |
|---|---|
| `measures.py` | the measures below, in mm: the one place to change a size |
| `shapes.py` | the meshes: turned parts, real knurling, raised letters |
| `materials.py` | powder coat, casting, chrome, bare steel, brass, urethane; no texture files |
| `studio.py` | the soft boxes, the cameras, the render settings |
| `render.py` | renders the parts, whole loads to compare with, and the big pictures |
| `glb.py` | the same meshes, lighter, as GLB files for a 3D viewer (bar and collar, kg plates, lb plates, dumbbells) |
| `pack.py` | makes `assets/equipment/*.webp` and `lib/design/components/equipment_parts.dart` |

## Build

Needs Blender 4.5 LTS and, for `pack.py`, Python with Pillow and numpy. The letters are Inter in one
heavy weight, made from the app's own font (OFL; `--remove-overlaps` needs `skia-pathops`, without it
strokes that cross leave holes in the raised letters):

```sh
cd next/app
fonttools varLib.instancer --remove-overlaps assets/fonts/Inter-Variable.ttf opsz=32 wght=850 -o /tmp/heavy.ttf
export FITTIN_HEAVY_FONT=/tmp/heavy.ttf
for what in stage front dumbbells; do
  blender -b --factory-startup --python tool/models/render.py -- $what /tmp/parts
done
python3 tool/models/pack.py /tmp/parts
```

With `FITTIN_GPU=1` it renders on the first card that `CUDA_VISIBLE_DEVICES` shows (OptiX), else on
the processor with `THREADS` threads. `--spp 512` for the final parts, about 40 to see something.

One part again: `… render.py -- stage /tmp/parts kg25`. Other pictures:

| Command | Picture |
|---|---|
| `lineup OUT kg` (`lb`, `bells 10 30`) | all plates of a unit, or some dumbbells, in a row |
| `load OUT kg25 kg15 kg1_25` | a whole load as Blender sees it, to compare the app with |
| `hero OUT kg25 …`, `hero_collar`, `hero_knurl`, `hero_dumbbells OUT 30` | large stills |
| `hero_bar OUT kg25 kg25 …` | the whole bar on the floor, the innermost plates facing in |

GLB files: `blender -b --factory-startup --python tool/models/glb.py -- /tmp/glb draco`.

## Measures and sources

**Rules.** IPF Technical Rules Book, "Bars and Discs"
([2024 edition](https://www.fpio.org.ru/data/04-docs/IPF_Technical_Rules_Book_2024_24_Jan.pdf),
[current rules](https://www.powerlifting.sport/rules/codes/info/technical-rules)): bar at most 2.2 m,
1.31–1.32 m between the collar faces, shaft 28–29 mm, sleeves 50–52 mm, marks 81 cm apart, no chrome on
the knurling; knurling guideline 120 mm centre knurl, inner knurling from 440 mm before the collar face,
ring mark at 240–245 mm; discs at most 45 cm; 15 kg yellow, 20 kg blue, 25 kg red, 10 kg and under any
colour; heavier discs inside; collars of 2.5 kg, always used.

**Bar** (maker's data sheet, IPF powerlifting competition bar 20 kg,
[3061173](https://cdn.shopify.com/s/files/1/0262/8157/4456/files/3061173_product-sheet-eleiko-ipf-powerlifting-competition-bar-20-kg.pdf)
and [3085900](https://eleiko.com/en/equipment/bars/powerlifting/3085900-eleiko-ipf-powerlifting-competition-bar-20-kg)):
length 2200, shaft 29 of bare steel, sleeve 50 × 433 loadable, chrome, flange 12 wide. These add up:
2 × (655 + 12 + 433) = 2200. The flange's diameter (81) is measured on the maker's photo, where the
sleeve gives the scale. (The 41.5 cm often quoted is the sleeve of the para bar.)

**Plates** (data sheets of the IPF competition plates, article 3060350,
[25 kg](https://media.eleiko.com/admin/download-product-sheet.aspx?language=en-us&articlecode=3060350-25&view=true),
the others with `-20`, `-15`, `-10`, `-0500`, `-0250`, `-0125`, `-0050`, `-0025`):

| kg | 25 | 20 | 15 | 10 | 5 | 2.5 | 1.25 | 0.5 | 0.25 |
|---|---|---|---|---|---|---|---|---|---|
| diameter mm | 450 | 450 | 400 | 325 | 228 | 190 | 160 | 134 | 112 |
| thickness mm | 27 | 20 | 19 | 19 | 20 | 15 | 12 | 8 | 7 |

The face is milled as deep as it must be for a steel plate of that size to weigh what it says
(`shapes.solve_depth`), so the models are "calibrated" too. 50 kg (green) and 1 kg are not in that
range; their sizes are ours.

**lb plates**: the diameters of calibrated lb plates
([maker's table](https://www.roguefitness.com/rogue-calibrated-lb-steel-plates)): 55 and 45 lb 450,
35 lb 400, 25 lb 325, 10 lb 228, 5 lb 190, 2.5 lb 160, 1 lb 134, 0.5 lb 112. No thickness is published;
ours follow from the weight. Grey hammertone enamel on cast iron, the lb plates' colour in the app.

**Collar** ([data sheet 3001681](https://cdn.shopify.com/s/files/1/0262/8157/4456/files/3001681_product-sheet-eleiko-ipf-powerlifting-competition-barbell-collars-pair.pdf)):
2.5 kg, 120 × 94 × 70, 50 mm bore, chrome, a hexagon with a grooved ring and a screw with a T lever.
It is the model made for IPF meets; the round collars of newer meets are not modelled.

**Dumbbells** (data sheets of a competition maker's urethane dumbbells, article 3060990, sheets
`-0010` to `-0600`, [30 kg](https://media.eleiko.com/admin/download-product-sheet.aspx?language=en-us&articlecode=3060990-0300&view=true)):
grip 130; head × length 150 × 253 (10 kg), 170 × 312 (20), 180 × 362 (30), 190 × 396 (40), 200 × 426
(50), 200 × 474 (60). Heads have twelve soft flats, so they do not roll. Above 60 kg the sizes are ours.

## What is ours

The equipment follows the measures and the general look of competition equipment. It carries no maker's
name, logo or federation mark: where a plate has a brand, ours say FITTIN and CALIBRATED. The weight
stands at the top and the bottom of a plate, because the sleeve and the collar hide the sides. In the
app every plate shows its face; the rule book turns the innermost one inward, where nobody could read it.
