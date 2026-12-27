"""Renders the parts and the pictures. Runs inside Blender (see README.md):

    blender -b --factory-startup --python render.py -- WHAT OUT_DIR [name ...] [--spp N]

WHAT: stage | front | dumbbells   the parts of the app, one PNG each and a table of anchors
      lineup                      kg | lb | bells 5 20 ...: a quick look at the models
      load                        a whole load in the stage view, to compare the app with
      hero | hero_dumbbells       the big pictures
"""

import argparse
import json
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import materials  # noqa: E402
import measures as m  # noqa: E402
import shapes  # noqa: E402
import studio  # noqa: E402

LEVER = math.radians(75)

# Which plate stands for a colour where a chrome part mirrors its neighbour.
MIRRORED = {"red": "kg25", "blue": "kg20", "yellow": "kg15", "green": "kg10", "white": "kg5",
            "black": "kg2_5", "chrome": "kg1_25", "iron": "lb45"}


def start(spp, noise=0.012):
    studio.reset()
    materials.FONTS.clear()
    materials.use_fonts(heavy=os.environ.get("FITTIN_HEAVY_FONT", HERE + "/build/heavy.ttf"))
    studio.settings(samples=spp, noise=noise, threads=int(os.environ.get("THREADS", "4")))
    studio.lights()


def meshes(root):
    return [ob for ob in root.children_recursive if ob.type == "MESH"]


def move(root, x):
    root.location = (x * shapes.U, 0, 0)


def flags(root, camera=True, holdout=False):
    for ob in meshes(root):
        ob.visible_camera = camera
        ob.is_holdout = holdout


class Sheet:
    """Renders parts, each in its own tight picture, and remembers where x = 0 is on it."""

    def __init__(self, out, view, azimuth, elevation, px):
        self.out, self.view, self.px = out, view, px
        self.angles = (azimuth, elevation)
        self.table = f"{out}/{view}.json"
        self.parts = {}
        if os.path.exists(self.table):
            self.parts = json.load(open(self.table))["parts"]

    def shoot(self, name, roots, margin=3, keep=None):
        """`keep` limits the picture to a span of x in mm (for a long sleeve)."""
        _, r, u = studio.view_axes(*self.angles)
        bpy.context.view_layer.update()
        lo, hi = np.array([1e9, 1e9]), np.array([-1e9, -1e9])
        for root in roots:
            for ob in meshes(root):
                co = np.empty(len(ob.data.vertices) * 3, np.float32)
                ob.data.vertices.foreach_get("co", co)
                mat = np.array(ob.matrix_world)
                co = co.reshape(-1, 3) @ mat[:3, :3].T + mat[:3, 3]
                if keep:
                    co = co[(co[:, 0] >= keep[0] * shapes.U) & (co[:, 0] <= keep[1] * shapes.U)]
                    if not len(co):
                        continue
                p = np.stack([co @ np.array(r), -(co @ np.array(u))], 1) / shapes.U * self.px
                lo, hi = np.minimum(lo, p.min(0)), np.maximum(hi, p.max(0))
        w, h = (int(v) for v in np.ceil(hi - lo + 2 * margin))
        anchor = (float(margin - lo[0]), float(margin - lo[1]))
        studio.ortho(*self.angles, w, h, self.px, anchor)
        studio.shoot(f"{self.out}/{self.view}_{name}.png")
        self.parts[name] = {"w": w, "h": h, "ax": round(anchor[0], 3), "ay": round(anchor[1], 3)}
        json.dump({"angles": self.angles, "px": self.px, "parts": self.parts},
                  open(self.table, "w"), indent=1)
        print("part", name, w, h, flush=True)


STAGE = (50.0, 11.0, 1.12)
FRONT = (90.0, 0.0, 0.62)


def blank(unit):
    """A plate without letters, for a weight that has no picture: the app writes it on."""
    return m.Plate(unit, 5, 228, 20, "iron", "white", 42, 12)


def stage(out, names, spp):
    want = lambda n: not names or n in names  # noqa: E731
    if want("bar"):
        start(spp)
        # Past the middle, for wide screens.
        bar = shapes.bar_half()
        half = shapes.bar_half(front_only=False)
        half.rotation_euler = (0, 0, math.pi)
        half.location = (2 * (-m.FLANGE_W - m.HALF_SHAFT) * shapes.U, 0, 0)
        for ob in meshes(half):
            if ob.name.startswith(("sleeve", "cap")):
                ob.hide_render = True
        Sheet(out, "stage", *STAGE).shoot("bar", [bar, half], keep=(-930, 1000))
    for key, plate in m.PLATES.items():
        if want(key):
            start(spp)
            bar = shapes.bar_half(left=-40)
            flags(bar, camera=False)
            Sheet(out, "stage", *STAGE).shoot(key, [shapes.plate(plate)])
    for unit in ("kg", "lb"):
        if want("blank_" + unit):
            start(spp)
            bar = shapes.bar_half(left=-40)
            flags(bar, camera=False)
            Sheet(out, "stage", *STAGE).shoot("blank_" + unit, [shapes.plate(blank(unit), label="")])
    for paint, key in MIRRORED.items():
        for part in ("collar", "sleeve"):
            if not want(f"{part}_{paint}"):
                continue
            start(spp)
            plate = m.PLATES[key]
            wall = shapes.plate(plate)
            move(wall, -plate.thickness)  # its face at x = 0
            flags(wall, holdout=True)
            bar = shapes.bar_half(left=-40)
            clamp = shapes.collar(LEVER)
            flags(clamp if part == "sleeve" else bar, holdout=True)
            if part == "collar":
                Sheet(out, "stage", *STAGE).shoot(f"collar_{paint}", [clamp])
            else:
                strip_of_sleeve(out, bar, paint)


def strip_of_sleeve(out, bar, paint):
    """260 mm of the sleeve with what it mirrors; the packer fades it out toward the end."""
    r = m.SLEEVE_R * shapes.U
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=r, depth=2.6,
                                        location=(1.3, 0, 0), rotation=(0, math.pi / 2, 0))
    box = bpy.context.object
    box.hide_render = True
    holder = bpy.data.objects.new("holder", None)
    bpy.context.collection.objects.link(holder)
    box.parent = holder
    Sheet(out, "stage", *STAGE).shoot(f"sleeve_{paint}", [holder])


def front(out, names, spp):
    want = lambda n: not names or n in names  # noqa: E731
    if want("bar"):
        start(spp)
        right = shapes.bar_half(front_only=False)
        left = shapes.bar_half(front_only=False)
        left.rotation_euler = (0, 0, math.pi)
        left.location = (2 * (-m.FLANGE_W - m.HALF_SHAFT) * shapes.U, 0, 0)
        Sheet(out, "front", *FRONT).shoot("bar", [right, left])
    for key, plate in m.PLATES.items():
        if want(key):
            start(spp)
            Sheet(out, "front", *FRONT).shoot(key, [shapes.plate(plate)])
    for unit in ("kg", "lb"):
        if want("blank_" + unit):
            start(spp)
            Sheet(out, "front", *FRONT).shoot("blank_" + unit, [shapes.plate(blank(unit), label="")])
    if want("collar"):
        start(spp)
        Sheet(out, "front", *FRONT).shoot("collar", [shapes.collar(LEVER)])


BELL = (42.0, 17.0, 1.0)


def dumbbells(out, names, spp):
    for i, (kg, diameter, length) in enumerate(m.DUMBBELLS):
        if names and str(i) not in names:
            continue
        start(spp)
        # Every size fills its picture alike; the app knows the real measures.
        _, elevation, _ = BELL
        px = 430.0 / (diameter + 0.24 * length)
        Sheet(f"{out}", f"bell{i}", BELL[0], elevation, px).shoot("bell", [shapes.dumbbell(kg)])


def assemble(keys, detail=False, whole=False):
    """`whole`: seen from all sides; the innermost plate then faces in, as the rule book wants."""
    bar = shapes.bar_half(detail=detail, front_only=not whole)
    x = 0.0
    for i, key in enumerate(keys):
        plate = shapes.plate(m.PLATES[key])
        if whole and i == 0:
            plate.rotation_euler = (0, 0, math.pi)
            move(plate, x + m.PLATES[key].thickness)
        else:
            move(plate, x)
        x += m.PLATES[key].thickness + 0.15
    if keys:
        move(shapes.collar(LEVER), x)
    return bar


def lineup(out, names, spp):
    """All plates of a unit, or some dumbbells, side by side: a look before the long renders."""
    start(spp, 0.04)
    x = 0.0
    if names[0] == "bells":
        for name in names[1:]:
            bell = shapes.dumbbell(float(name), name)
            diameter, _ = shapes.dumbbell_size(float(name))
            bell.location = (0, x * shapes.U, 0)
            x += diameter * 1.35
        view = (42, 17)
    else:
        for plate in m.PLATES.values():
            if plate.unit == names[0]:
                x += plate.radius
                shapes.plate(plate).location = (0, x * shapes.U, 0)
                x += plate.radius + 14
        view = (32, 12)
    px = 1500 / (x * math.cos(math.radians(view[0])) + 260)
    studio.ortho(*view, 1500, 520, px, (120, 300))
    studio.shoot(f"{out}/lineup_{names[0]}.png")


def load(out, names, spp):
    start(spp)
    assemble(names)
    studio.ortho(*STAGE[:2], 1000, 560, STAGE[2], (600, 260))
    studio.shoot(f"{out}/load_{'_'.join(names)}.png")


def hero(out, names, spp, width):
    start(spp, 0.015)
    assemble(names or ["kg25"], detail=True)
    studio.floor(-225)
    size = (width, int(width * 0.625))
    studio.long_lens(48, 12, 3350, 150, (-10, 0, -14), size, shift=(0.02, 0))
    studio.shoot(f"{out}/hero_{'_'.join(names or ['kg25'])}.png")


def hero_bar(out, names, spp, width):
    """The whole bar on the floor, loaded on both ends."""
    from mathutils import Matrix

    start(spp, 0.015)
    assemble(names, detail=True, whole=True)
    bpy.context.view_layer.update()
    # The middle of the bar goes to the origin; the other end is the same one, turned around.
    to_right = Matrix.Translation(((m.HALF_SHAFT + m.FLANGE_W) * shapes.U, 0, 0))
    to_left = Matrix.Rotation(math.pi, 4, "Z") @ to_right
    for ob in [ob for ob in bpy.data.objects if ob.type == "MESH"]:
        world = ob.matrix_world.copy()
        twin = bpy.data.objects.new(ob.name, ob.data)
        bpy.context.collection.objects.link(twin)
        twin.matrix_world = to_left @ world
        ob.parent = None
        ob.matrix_world = to_right @ world
    studio.floor(-225)
    size = (width, int(width * 0.42))
    studio.long_lens(54, 12, 7800, 144, (30, 0, -10), size)
    studio.shoot(f"{out}/hero_bar.png")


def hero_knurl(out, names, spp, width):
    """Close: the ring marks, the knurling and the shoulder of the empty bar."""
    start(spp, 0.015)
    assemble([], detail=True)
    size = (width, int(width * 0.5))
    studio.long_lens(56, 17, 2400, 190, (-130, 0, 0), size)
    studio.shoot(f"{out}/hero_knurl.png")


def hero_collar(out, names, spp, width):
    """Close: the collar on the plates."""
    start(spp, 0.015)
    assemble(names or ["kg25", "kg20", "kg5"], detail=True)
    size = (width, int(width * 0.625))
    studio.long_lens(44, 16, 2600, 200, (86, 0, 22), size)
    studio.shoot(f"{out}/hero_collar.png")


def hero_dumbbells(out, names, spp, width):
    kg = float((names or ["30"])[0])
    diameter, _ = shapes.dumbbell_size(kg)
    start(spp, 0.015)
    near = shapes.dumbbell(kg, f"{kg:g}", detail=True)
    far = shapes.dumbbell(kg, f"{kg:g}", detail=True)
    far.location = (-0.35, diameter * 1.28 * shapes.U, 0)
    studio.floor(-diameter / 2)
    size = (width, int(width * 0.625))
    studio.long_lens(40, 20, 2600, 150, (0, diameter * 0.52, -4), size)
    studio.shoot(f"{out}/hero_dumbbell_{kg:g}.png")


def main():
    args = argparse.ArgumentParser()
    args.add_argument("what")
    args.add_argument("out")
    args.add_argument("names", nargs="*")
    args.add_argument("--spp", type=int, default=160)
    args.add_argument("--width", type=int, default=1600)
    a = args.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    os.makedirs(a.out, exist_ok=True)
    if a.what.startswith("hero"):
        globals()[a.what](a.out, a.names, a.spp, a.width)
    else:
        globals()[a.what](a.out, a.names, a.spp)


main()
