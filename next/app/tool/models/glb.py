"""Writes the models as GLB for a viewer: the same meshes, lighter, with plain materials and two
small normal maps (knurling, cast texture) made here. Every part is at its own origin, so that the
viewer can put any load together: `bar.glb` (half a bar with x = 0 at the flange, the collar),
`plates_kg.glb`, `plates_lb.glb` (x = 0 at the back of a plate) and one file per dumbbell.

    blender -b --factory-startup --python glb.py -- OUT_DIR [draco]
"""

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
PLATES = {
    "kg": ["kg25", "kg20", "kg15", "kg10", "kg5", "kg2_5", "kg1_25"],
    "lb": ["lb45", "lb35", "lb25", "lb10", "lb5", "lb2_5"],
}
DUMBBELLS = {"kg": [5, 10, 16, 22.5, 30, 40, 50], "lb": [10, 25, 50, 75, 100]}

# colour, metallic, roughness, coat, normal map
PLAIN = {
    "chrome": ((0.78, 0.79, 0.81), 1, 0.12, 0, None),
    "chrome_sleeve": ((0.78, 0.79, 0.81), 1, 0.15, 0, None),
    "chrome_turned": ((0.76, 0.77, 0.79), 1, 0.17, 0, None),
    "chrome_cast": ((0.70, 0.71, 0.73), 1, 0.32, 0, "cast"),
    "chrome_satin": ((0.64, 0.65, 0.67), 1, 0.23, 0, None),
    "chrome_knurl": ((0.52, 0.53, 0.545), 1, 0.30, 0, "knurl"),
    "steel": ((0.60, 0.60, 0.60), 1, 0.30, 0, None),
    "steel_shaft": ((0.54, 0.55, 0.56), 1, 0.22, 0, None),
    "steel_knurl": ((0.40, 0.40, 0.405), 1, 0.38, 0, "knurl"),
    "steel_plate": ((0.72, 0.72, 0.73), 1, 0.34, 0, None),
    "brass": ((0.80, 0.56, 0.22), 1, 0.34, 0, None),
    "seal": ((0.011, 0.012, 0.013), 0, 0.45, 0, None),
    "urethane": ((0.011, 0.012, 0.013), 0, 0.46, 0, "cast"),
    "urethane_letter": ((0.013, 0.014, 0.015), 0, 0.28, 0, None),
    "letter_white": ((0.82, 0.84, 0.85), 0, 0.45, 0, None),
    "letter_black": ((0.008, 0.0085, 0.010), 0, 0.45, 0, None),
    "letter_dark": ((0.013, 0.015, 0.017), 0, 0.40, 0, None),
    "engraved": ((0.011, 0.011, 0.010), 0, 0.6, 0, None),
}


def normal_map(name, height, strength):
    """A tileable normal map from a height field."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(height)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    size = height.shape[0]
    image = bpy.data.images.new(name, size, size, alpha=False)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(
        np.dstack([n * 0.5 + 0.5, np.ones((size, size))]).astype(np.float32).ravel()
    )
    image.pack()
    return image


def maps():
    size = 256
    y, x = np.mgrid[0:size, 0:size] / size
    tri = lambda t: 1 - np.abs(2 * (t - np.floor(t)) - 1)  # noqa: E731
    u, v = x * 4, y * 4
    ridge = np.minimum(tri(u + v), tri(u - v))
    knurl = np.minimum(ridge * 1.5, 1) - 0.4 * np.clip((ridge - 0.74) / 0.26, 0, 1)
    rng = np.random.default_rng(7)
    f = np.fft.fft2(rng.standard_normal((size, size)))
    k = np.hypot(*np.meshgrid(np.fft.fftfreq(size), np.fft.fftfreq(size)))
    cast = np.real(np.fft.ifft2(f * np.exp(-((k - 0.05) ** 2) / 0.0012)))
    return {
        "knurl": normal_map("knurl", knurl, 7.0),
        "cast": normal_map("cast", cast / cast.std(), 0.16),
    }


def plain(name, images):
    base = name[:-5] if name.endswith("_cast") else name
    if base in materials.PAINTS:
        colour, cast = materials.srgb(materials.PAINTS[base])[:3], name.endswith("_cast")
        iron = base == "iron"
        spec = (colour, 0.4 if iron else 0, 0.40 if cast else 0.34, 0.25, "cast" if cast else None)
    else:
        spec = PLAIN[name]
    colour, metal, rough, coat, normal = spec
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    t = mat.node_tree
    b = t.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if coat:
        b.inputs["Coat Weight"].default_value = coat
        b.inputs["Coat Roughness"].default_value = 0.16
    if normal:
        tex = t.nodes.new("ShaderNodeTexImage")
        tex.image = images[normal]
        bump = t.nodes.new("ShaderNodeNormalMap")
        t.links.new(tex.outputs[0], bump.inputs["Color"])
        t.links.new(bump.outputs[0], b.inputs["Normal"])
    return mat


def rod(name, x0, x1, r, pitch, depth, mat, samples=7, front_only=False):
    """Instead of real knurling: a smooth rod, the diamonds come from the normal map."""
    profile = shapes.Profile(r - depth, x0).to(r - 0.1, x0 + 0.4, mat).to(r - 0.1, x1 - 0.4, mat)
    return shapes.lathe(name, profile.to(r - depth, x1, mat), 64)


def uv(ob):
    """Around and along for rods, flat for faces; one unit is one tile of the maps."""
    mesh = ob.data
    n = len(mesh.loops)
    co = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3) / shapes.U
    index = np.empty(n, np.int32)
    mesh.loops.foreach_get("vertex_index", index)
    p = co[index]
    if any(s.material and "knurl" in s.material.name for s in ob.material_slots):
        r = float(np.hypot(p[:, 1], p[:, 2]).max())
        around = round(2 * math.pi * r / (4 * m.KNURL_PITCH))
        a = np.arctan2(p[:, 2], p[:, 1]) / (2 * math.pi)
        # Loops of a face that crosses the seam stay together.
        start = np.empty(len(mesh.polygons), np.int32)
        total = np.empty(len(mesh.polygons), np.int32)
        mesh.polygons.foreach_get("loop_start", start)
        mesh.polygons.foreach_get("loop_total", total)
        first = np.repeat(a[start], total)
        a = np.where(a - first > 0.5, a - 1, np.where(a - first < -0.5, a + 1, a))
        st = np.stack([a * around, p[:, 0] / (4 * m.KNURL_PITCH)], 1)
    else:
        st = np.stack([p[:, 1] + p[:, 0], p[:, 2] + p[:, 0]], 1) / 46.0
    layer = mesh.uv_layers.new(name="uv")
    layer.data.foreach_set("uv", st.astype(np.float32).ravel())


def join(root, name):
    """One object per part, so that a plate is one mesh."""
    parts = [ob for ob in root.children_recursive if ob.type == "MESH"]
    for ob in parts:
        uv(ob)
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    for ob in parts:
        world = ob.matrix_world.copy()
        ob.parent = None
        ob.matrix_world = world
        ob.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.data.objects.remove(root)
    joined = bpy.context.view_layer.objects.active
    joined.name = joined.data.name = name
    return joined


def export(path):
    bpy.ops.object.select_all(action="DESELECT")
    # Metres.
    root = bpy.data.objects.new("root", None)
    bpy.context.collection.objects.link(root)
    for ob in [o for o in bpy.data.objects if o.type == "MESH" and o.parent is None]:
        ob.parent = root
    root.scale = (0.1, 0.1, 0.1)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_apply=False, export_yup=True,
        export_draco_mesh_compression_enable="draco" in sys.argv,
        export_image_format="AUTO", export_animations=False, export_cameras=False,
    )
    faces = {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons)
             for ob in bpy.data.objects if ob.type == "MESH"}
    print("glb", os.path.basename(path), os.path.getsize(path) // 1024, "kB, triangles", faces)


def start():
    studio.reset()
    materials.FONTS.clear()
    materials.use_fonts(heavy=os.environ.get("FITTIN_HEAVY_FONT", HERE + "/build/heavy.ttf"))
    images = maps()
    names = [*PLAIN, *materials.PAINTS, *(p + "_cast" for p in materials.PAINTS)]
    for name in names:
        plain(name, images)


def bar(out):
    start()
    join(shapes.bar_half(front_only=False), "bar")
    join(shapes.collar(LEVER), "collar")
    export(f"{out}/bar.glb")


def plates(out, unit):
    start()
    for key in PLATES[unit]:
        join(shapes.plate(m.PLATES[key], segments=128), key)
    export(f"{out}/plates_{unit}.glb")


def dumbbell(out, weight, unit):
    start()
    kg = weight * (1 if unit == "kg" else 0.45359237)
    join(shapes.dumbbell(kg, f"{weight:g}"), "dumbbell")
    export(f"{out}/dumbbell_{unit}{f'{weight:g}'.replace('.', '_')}.glb")


if __name__ == "__main__":
    folder = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(folder, exist_ok=True)
    shapes.knurl = rod
    bar(folder)
    for unit in PLATES:
        plates(folder, unit)
        for weight in DUMBBELLS[unit]:
            dumbbell(folder, weight, unit)
