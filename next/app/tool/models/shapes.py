"""Meshes of the bar, plates, collar and dumbbells, built from measures.py.

One Blender unit is 100 mm. The bar lies along +X (toward the end of the sleeve), Z is up and
the viewer is at -Y. x = 0 is the outer face of the flange, where the first plate sits; a plate
is built with its back at x = 0 and its face toward +X.
"""

import math

import bpy
import numpy as np

import materials
import measures as m

U = 0.01  # units per mm


def mesh_object(name, verts, faces, mats, face_mats=None, smooth=True):
    """Verts in mm; faces a list of tuples or an (n, 4) array."""
    mesh = bpy.data.meshes.new(name)
    verts = np.asarray(verts, dtype=np.float64) * U
    if isinstance(faces, np.ndarray):
        mesh.vertices.add(len(verts))
        mesh.vertices.foreach_set("co", verts.astype(np.float32).ravel())
        n, k = faces.shape
        mesh.loops.add(n * k)
        mesh.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
        mesh.polygons.add(n)
        mesh.polygons.foreach_set("loop_start", np.arange(0, n * k, k, dtype=np.int32))
    else:
        mesh.from_pydata(verts.tolist(), [], faces)
    for mat in mats:
        mesh.materials.append(materials.get(mat))
    if face_mats is not None:
        mesh.polygons.foreach_set("material_index", np.asarray(face_mats, dtype=np.int32))
    mesh.polygons.foreach_set("use_smooth", np.full(len(mesh.polygons), smooth))
    mesh.update(calc_edges=True)
    mesh.validate()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    return ob


def group(name, parts):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for part in parts:
        if part is not None:
            part.parent = root
    return root


# ---- Turned parts ----


class Profile:
    """A path of (r, x) with rounded corners; every span has a material."""

    def __init__(self, r, x):
        self.points = [(r, x, 0.0)]
        self.spans = []

    def to(self, r, x, mat, round=0.0):
        """`round` rounds the corner at this point."""
        self.points.append((r, x, round))
        self.spans.append(mat)
        return self

    def build(self, steps=6):
        pts, mats = [], []
        P = [np.array(p[:2], float) for p in self.points]
        closed = np.allclose(P[0], P[-1])
        n = len(P)
        for i in range(n):
            rad = self.points[i][2]
            before = P[i - 1] if i > 0 else (P[-2] if closed else None)
            after = P[i + 1] if i < n - 1 else (P[1] if closed else None)
            mat = self.spans[min(i, n - 2)]
            if before is None or after is None:
                pts.append(P[i])
                mats.append(mat)
                continue
            a, b = before - P[i], after - P[i]
            la, lb = np.linalg.norm(a), np.linalg.norm(b)
            a, b = a / la, b / lb
            if rad <= 0:
                # A sharp corner: points close by keep the flats beside it flat.
                old = self.spans[i - 1] if i > 0 else mat
                if a @ b > -0.95:
                    pts.append(P[i] + a * min(0.1, la * 0.3))
                    mats.append(old)
                pts.append(P[i])
                mats.append(mat)
                if a @ b > -0.95:
                    pts.append(P[i] + b * min(0.1, lb * 0.3))
                    mats.append(mat)
                continue
            half = math.acos(np.clip(a @ b, -1, 1)) / 2
            cut = min(rad / math.tan(half), la * 0.49, lb * 0.49)
            rad = cut * math.tan(half)
            if np.linalg.norm(a + b) < 1e-6:  # a straight line has no corner
                pts.append(P[i])
                mats.append(mat)
                continue
            mid = (a + b) / np.linalg.norm(a + b)
            centre = P[i] + mid * rad / math.sin(half)
            va, vb = P[i] + a * cut - centre, P[i] + b * cut - centre
            sweep = math.pi - 2 * half
            # A support point just outside the arc keeps the flat next to it flat.
            pts.append(P[i] + a * min(cut + 0.12, la * 0.5))
            mats.append(self.spans[i - 1] if i > 0 else mat)
            for k in range(steps + 1):
                t = k / steps
                v = (math.sin((1 - t) * sweep) * va + math.sin(t * sweep) * vb) / math.sin(sweep)
                pts.append(centre + v)
                mats.append(self.spans[i - 1] if (t < 0.5 and i > 0) else mat)
            pts.append(P[i] + b * min(cut + 0.12, lb * 0.5))
            mats.append(mat)
        return np.array(pts), mats[: len(pts) - 1]


def volume(profile):
    """Of the turned body, in mm3 (Pappus; the profile is a closed loop)."""
    pts, _ = profile.build()
    r, x = pts[:, 0], pts[:, 1]
    r2, x2 = np.roll(r, -1), np.roll(x, -1)
    return abs(math.pi / 3 * np.sum((r * r + r * r2 + r2 * r2) * (x2 - x)))


def lathe(name, profile, segments=256, steps=6):
    pts, mats = profile.build(steps)
    if np.allclose(pts[0], pts[-1]):
        pts[-1] = pts[0]
    n = len(pts)
    a = np.linspace(0, 2 * math.pi, segments, endpoint=False)
    r, x = pts[:, 0][:, None], pts[:, 1][:, None]
    verts = np.stack(
        [np.broadcast_to(x, (n, segments)), r * np.cos(a), r * np.sin(a)], axis=-1
    ).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(segments), indexing="ij")
    j2 = (j + 1) % segments
    faces = np.stack(
        [i * segments + j, i * segments + j2, (i + 1) * segments + j2, (i + 1) * segments + j],
        axis=-1,
    ).reshape(-1, 4)
    # Outward normals whichever way the path runs.
    if np.sum((pts[1:, 0] + pts[:-1, 0]) ** 2 * np.diff(pts[:, 1])) < 0:
        faces = faces[:, ::-1]
    names = list(dict.fromkeys(mats))
    index = np.repeat([names.index(k) for k in mats], segments)
    return mesh_object(name, verts, faces, names, index)


def knurl(name, x0, x1, r, pitch, depth, mat, samples=7, front_only=False):
    """A knurled cylinder in real geometry: two crossing sets of grooves with little craters
    on top of the diamonds, as a competition bar has them."""
    starts = round(2 * math.pi * r / pitch)
    turn = math.pi * 1.25 if front_only else 2 * math.pi
    # Whole samples per diamond, or the light beats in waves along the bar.
    step = 2 * math.pi / (starts * samples)
    na = round(turn / step)
    # The half toward the viewer (-Y, a little from above).
    first = math.pi - turn / 2 - 0.2 if front_only else 0.0
    first = round(first / step) * step
    a = first + step * np.arange(na + (1 if front_only else 0))
    dx = pitch / samples
    x = np.concatenate([[x0], dx * np.arange(math.floor(x0 / dx) + 1, math.ceil(x1 / dx)), [x1]])
    nx = len(x)
    A, X = np.meshgrid(a, x)
    u, v = A * starts / (2 * math.pi), X / pitch
    tri = lambda t: 1 - np.abs(2 * (t - np.floor(t)) - 1)  # noqa: E731
    h = np.minimum(tri(u + v), tri(u - v))
    h = np.minimum(h * 1.5, 1.0)
    crater = np.clip((np.minimum(tri(u + v), tri(u - v)) - 0.74) / 0.26, 0, 1)
    h = h - 0.45 * crater
    fade = np.clip(np.minimum(X - x0, x1 - X) / 0.8, 0, 1)
    R = r - depth + depth * h * fade
    verts = np.stack([X, R * np.cos(A), R * np.sin(A)], axis=-1).reshape(-1, 3)
    m_a = len(a)
    i, j = np.meshgrid(np.arange(nx - 1), np.arange(m_a - (1 if front_only else 0)), indexing="ij")
    j2 = (j + 1) % m_a
    faces = np.stack(
        [i * m_a + j, i * m_a + j2, (i + 1) * m_a + j2, (i + 1) * m_a + j], axis=-1
    ).reshape(-1, 4)
    ob = mesh_object(name, verts, faces, [mat])
    # How high a point stands, for the dirt and shade in the grooves.
    ob.data.attributes.new("height", "FLOAT", "POINT").data.foreach_set(
        "value", (h * fade).astype(np.float32).ravel()
    )
    return ob


# ---- Letters ----


def letters(text, size, height, mats, tracking=1.0, font="heavy", bevel=0.35):
    """A text as a mesh: x to the right and y up, centred, `size` = height of a capital in mm.

    mats: (top, side).
    """
    curve = bpy.data.curves.new("text", "FONT")
    curve.body = text
    curve.font = materials.font(font)
    curve.align_x, curve.align_y = "CENTER", "BOTTOM_BASELINE"
    curve.space_character = tracking
    curve.size = size / 0.727 * U  # Inter: capitals are 0.727 em
    curve.resolution_u = 8
    curve.extrude = max(height - bevel, 0.05) * U / 2
    curve.bevel_depth = bevel * U
    curve.bevel_resolution = 1
    curve.offset = -bevel * U * 0.6
    ob = bpy.data.objects.new("text", curve)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    co = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3) / U
    mid = (co[:, 0].min() + co[:, 0].max()) / 2
    co[:, 0] -= mid
    co[:, 1] -= size / 2
    faces = [tuple(p.vertices) for p in mesh.polygons]
    top = np.array([p.normal.z > 0.3 for p in mesh.polygons])
    bpy.data.meshes.remove(mesh)
    return co, faces, top, mats


def place(name, glyphs, x, radius=0.0, angle=0.0, turn=0.0, arc=False):
    """Letters onto a face at height x: straight at (radius, angle) turned by `turn`, or
    bent along the circle of that radius with their middle at `angle`."""
    co, faces, top, mats = glyphs
    if arc:
        a = angle - co[:, 0] / radius
        r = radius + co[:, 1]
        y, z = r * np.cos(a), r * np.sin(a)
    else:
        c, s = math.cos(turn), math.sin(turn)
        y = co[:, 0] * c - co[:, 1] * s + radius * math.cos(angle)
        z = co[:, 0] * s + co[:, 1] * c + radius * math.sin(angle)
    verts = np.stack([x + co[:, 2], y, z], axis=-1)
    ob = mesh_object(name, verts, faces, list(mats), np.where(top, 0, 1), smooth=False)
    return ob


# ---- Plates ----

LETTER = {"white": "letter_white", "black": "letter_black", "dark": "letter_dark"}


def plate_profile(p, depth):
    """Lip, a sloped ring, the recessed field, a raised hub and the bore."""
    R, T = p.radius, p.thickness
    big = p.diameter > 300
    skin = "chrome_turned" if p.paint == "chrome" else p.paint
    field = "chrome_cast" if p.paint == "chrome" else p.paint + "_cast"
    edge = min(5.0, T * 0.22)
    f = Profile(p.hole, T - 0.6)
    bore = p.hole + (3.4 if big else 2.0)
    f.to(p.hole + 0.6, T, "steel")
    f.to(bore, T, "steel")
    f.to(bore + 0.01, T, skin)
    f.to(p.hub, T, skin, 1.6 if big else 1.2)
    f.to(p.hub + depth * 0.32, T - depth, skin, 2.0 if big else 1.2)
    lip_in = R - p.lip
    if big:
        band = R * 0.105
        rise = depth * 0.34
        f.to(lip_in - band - 2, T - depth, field, 1.0)
        f.to(lip_in - band, T - depth + 0.9, skin, 0.8)
        f.to(lip_in - 5, T - depth + rise, skin, 1.2)
        f.to(lip_in - 3.6, T - depth + 0.2, skin, 0.8)
        f.to(lip_in - 1.2, T - depth + 0.2, skin, 0.8)
        f.to(lip_in, T, skin, 1.7)
    else:
        f.to(lip_in - depth * 0.35, T - depth, field, 1.2)
        f.to(lip_in, T, skin, 1.2)
    f.to(R, T, skin, edge)
    f.to(R, 0, skin, edge * 0.8)
    f.to(p.hole + 0.6, 0, skin)
    f.to(p.hole, 0.6, "steel")
    f.to(p.hole, T - 0.6, "steel")
    return f


def solve_depth(p):
    """How deep the field must be milled for a steel plate of this size to weigh what it says."""
    lo, hi = 0.8, p.thickness * 0.62
    mass = lambda d: volume(plate_profile(p, d)) * m.STEEL  # noqa: E731
    if mass(hi) > p.mass:
        return hi
    if mass(lo) < p.mass:
        return lo
    for _ in range(40):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if mass(mid) > p.mass else (lo, mid)
    return (lo + hi) / 2


def plate(p, segments=None, label=None):
    """`label` None writes the plate's weight; "" leaves the plate blank."""
    label = p.label if label is None else label
    big = p.diameter > 300
    depth = min(solve_depth(p), 9.5)
    skin = "chrome_turned" if p.paint == "chrome" else p.paint
    top = LETTER[p.letters]
    parts = [lathe(f"{p.key}_body", plate_profile(p, depth), segments or (384 if big else 288))]
    base = p.thickness - depth
    raised = min(depth * 0.62, 2.6)
    x = base + raised / 2
    mats = (top, skin)
    out = p.radius - p.lip - (p.radius * 0.105 + 4 if big else depth * 0.35 + 1)
    # Clear of the collar, which hides what is nearer than its corners.
    inner = max(p.hub + 2, 52.0) if p.radius > 75 else p.hub + 2
    mid = (inner + out) / 2
    room = out - inner
    if big:
        size = room * (0.76 if p.diameter > 350 else 0.86)
        small = room * 0.23
    else:
        size = room * (0.88 if len(label) < 4 else 0.92)
        small = room * 0.36
    if label:
        num = letters(label, size, raised, mats, tracking=1.0)
        for side in (0, 1):
            turn = math.pi * side
            parts.append(place(f"{p.key}_n{side}", num, x, mid, math.pi / 2 + turn, turn))
    if p.diameter >= 180:
        word = letters("FITTIN", small, raised * 0.8, mats, tracking=1.16)
        cal = letters("CALIBRATED", small * 0.72, raised * 0.8, mats, tracking=1.2)
        for text, angle in ((word, math.pi), (cal, 0.0)):
            parts.append(place(f"{p.key}_w", text, x - raised * 0.1, mid, angle, arc=True))
    return group(p.key, parts)


# ---- The bar ----


def bar_half(detail=False, front_only=True, left=None):
    """The shaft from the middle to the flange, the flange, the sleeve and its end cap."""
    outer = -m.FLANGE_W
    at = lambda d: outer - m.HALF_SHAFT + d  # noqa: E731  distance from the middle -> x
    samples = 9 if detail else 5
    left = at(0) if left is None else left
    parts = []

    def cut(d0, d1):
        a, b = max(at(d0), left), at(d1)
        return (a, b) if b > a + 0.5 else None

    for d0, d1 in ((0, m.CENTRE_KNURL), (m.SMOOTH_TO, m.RING_FROM), (m.RING_TO, m.KNURL_TO)):
        if span := cut(d0, d1):
            parts.append(
                knurl("knurl", *span, m.SHAFT_R, m.KNURL_PITCH, 0.5, "steel_knurl", samples,
                      front_only)
            )
    smooth_r = m.SHAFT_R - 0.12
    for d0, d1 in ((m.CENTRE_KNURL, m.SMOOTH_TO), (m.RING_FROM, m.RING_TO), (m.KNURL_TO, m.HALF_SHAFT + 2)):
        if span := cut(d0, d1):
            r = smooth_r - (0.35 if d0 == m.RING_FROM else 0)
            f = Profile(r - 0.3, span[0]).to(r, span[0] + 0.3, "steel_shaft")
            f.to(r, span[1] - 0.3, "steel_shaft").to(r - 0.3, span[1], "steel_shaft")
            parts.append(lathe("shaft", f, 128))
    parts.append(flange_and_sleeve())
    parts += end_cap()
    return group("bar", parts)


def flange_and_sleeve():
    W, FR, SR, L = m.FLANGE_W, m.FLANGE_R, m.SLEEVE_R, m.SLEEVE_L
    r0 = m.SHAFT_R
    f = Profile(r0 - 1, -W + 2.5).to(r0 + 3.2, -W + 2.5, "seal", 0.6)
    f.to(r0 + 3.2, -W - 1.2, "seal", 0.6).to(r0 + 6.0, -W - 1.2, "chrome", 0.5)
    f.to(r0 + 6.0, -W, "chrome")
    f.to(r0 + 7.0, -W, "chrome").to(r0 + 7.2, -W + 0.4, "chrome")
    f.to(FR - 6.2, -W + 0.4, "brass").to(FR - 6.0, -W, "chrome")
    f.to(FR, -W, "chrome", 2.2).to(FR, 0, "chrome", 1.6)
    f.to(SR + 2.2, 0, "chrome", 0.4).to(SR + 0.02, -1.0, "chrome", 0.5)
    f.to(SR, 1.0, "chrome")
    f.to(SR, L - 0.01, "chrome_sleeve", 1.8)
    f.to(SR - 3.2, L, "chrome", 0.5).to(SR - 3.6, L - 1.3, "chrome", 0.2)
    return lathe("sleeve", f, 256)


def end_cap():
    L, r = m.SLEEVE_L - 1.3, m.SLEEVE_R - 3.5
    f = Profile(0.0, L + 0.3).to(r - 0.7, L + 0.3, "brass", 0.3).to(r, L - 0.4, "brass")
    word = letters("FITTIN", 6.4, 0.14, ("engraved", "engraved"), tracking=1.1, bevel=0.03)
    return [lathe("cap", f, 128), place("cap_word", word, L + 0.32)]


# ---- The collar ----


def collar(lever_turn=0.0):
    """Built with its plate side at x = 0."""
    W, rw = m.COLLAR_W, m.COLLAR_RING_W
    bore = m.SLEEVE_R + 0.35
    ring = m.COLLAR_RING_R
    f = Profile(bore, 1.0).to(bore + 1.0, 0, "chrome").to(bore + 3.5, 0, "seal", 0.3)
    f.to(ring - 1.5, 0, "chrome", 0.5).to(ring - 0.4, 2.0, "chrome", 0.5)
    parts = [lathe("collar_front", f, 192)]
    parts.append(knurl("collar_knurl", 2.0, rw - 4, ring, 1.6, 0.4, "chrome_knurl", 6))
    g = Profile(ring - 0.4, rw - 4).to(ring - 2.4, rw - 3.2, "chrome", 0.4)
    g.to(ring - 2.4, rw + 2, "chrome")
    parts.append(lathe("collar_neck", g, 192))
    parts.append(hexagon("collar_hex", rw - 0.5, W, m.COLLAR_FLATS / 2, bore + 1.4))
    h = Profile(bore + 1.4, W).to(bore, W - 1.4, "chrome").to(bore, 1.0, "chrome")
    parts.append(lathe("collar_bore", h, 192))
    words = letters("FITTIN  ·  CALIBRATED", 5.6, 0.5, ("engraved", "chrome"), 1.12, bevel=0.1)
    parts.append(place("collar_word", words, W, 34.6, math.pi / 2, arc=True))
    kg = letters("2.5 KG", 5.6, 0.5, ("engraved", "chrome"), 1.12, bevel=0.1)
    parts.append(place("collar_kg", kg, W, 34.6, -math.pi / 2, arc=True))
    parts += lever(rw + (W - rw) / 2, m.COLLAR_FLATS / 2, lever_turn)
    return group("collar", parts)


def hexagon(name, x0, x1, apothem, bore):
    """A hexagon with a flat on top, all edges rounded; its outer face has a round opening."""
    n = 60  # points per side
    round_r = 5.0
    pts = []
    corner = apothem / math.cos(math.pi / 6)
    for k in range(6):
        a = math.pi / 6 * (2 * k)  # corners at 0, 60, ... degrees: flats up and down
        c = np.array([math.cos(a), math.sin(a)]) * (corner - round_r / math.cos(math.pi / 6))
        for t in np.linspace(-math.pi / 6, math.pi / 6, n // 6):
            pts.append(c + round_r * np.array([math.cos(a + t), math.sin(a + t)]))
    outline = np.array(pts)
    dirs = outline / np.linalg.norm(outline, axis=1)[:, None]
    e = 2.4
    rings = [(outline * ((apothem - 8) / apothem), x0)]
    steps = 6
    for k in range(steps + 1):
        t = math.pi / 2 * k / steps
        rings.append((outline - dirs * e * (1 - math.sin(t)), x0 + e * (1 - math.cos(t))))
    rings.append((outline, x0 + e + 0.15))
    rings.append((outline, x1 - e - 0.15))
    for k in range(steps + 1):
        t = math.pi / 2 * k / steps
        rings.append((outline - dirs * e * (1 - math.cos(t)), x1 - e * (1 - math.sin(t))))
    rings.append((outline - dirs * (e + 0.2), x1))
    rings.append((dirs * (bore + 0.2), x1))
    rings.append((dirs * bore, x1))
    count = len(outline)
    verts = np.concatenate([np.column_stack([np.full(count, x), o]) for o, x in rings])
    i, j = np.meshgrid(np.arange(len(rings) - 1), np.arange(count), indexing="ij")
    j2 = (j + 1) % count
    faces = np.stack(
        [i * count + j, i * count + j2, (i + 1) * count + j2, (i + 1) * count + j], axis=-1
    ).reshape(-1, 4)
    return mesh_object(name, verts, faces, ["chrome_satin"])


def lever(x, top, turn):
    """The screw, its head and the T bar through it. `turn` turns the lever about the screw."""

    def upright(name, prof, segments=96):
        ob = lathe(name, prof, segments)
        ob.rotation_euler = (0, -math.pi / 2, 0)  # its axis from X to Z
        ob.location = (x * U, 0, top * U)
        return ob

    thread = Profile(6.4, -1.0)
    for k in range(4):
        thread.to(6.4, 0.6 + k * 1.9, "chrome", 0.3).to(7.4, 1.4 + k * 1.9, "chrome", 0.3)
        thread.to(6.4, 2.2 + k * 1.9, "chrome", 0.3)
    head = Profile(0.0, 7.5).to(8.6, 7.5, "chrome", 0.8).to(8.6, 27.0, "chrome", 1.8)
    head.to(0.0, 27.0, "chrome")
    parts = [upright("lever_thread", thread), upright("lever_head", head)]
    L = m.COLLAR_LEVER
    f = Profile(0.0, -22.0).to(5.4, -22.0, "chrome", 0.9).to(5.4, -13.0, "chrome", 0.6)
    f.to(4.1, -13.0, "chrome", 0.2).to(4.1, L - 34, "chrome", 0.2)
    f.to(5.4, L - 34, "chrome", 0.6).to(5.4, L - 22, "chrome", 0.9).to(0.0, L - 22, "chrome")
    rod = lathe("lever_bar", f, 96)
    rod.location = (x * U, 0, (top + 17.5) * U)
    rod.rotation_euler = (0, 0, turn)
    return parts + [rod]


# ---- Dumbbells ----


def dumbbell_size(kg):
    """Head diameter and overall length for a weight, in steps as a rack has them."""
    for start, diameter, length in reversed(m.DUMBBELLS):
        if kg >= start:
            return diameter, length
    raise ValueError(kg)


SIDES = 12


def _section(blend, per_side=16):
    """The outline of a head: twelve flats with rounded edges, `blend` 0 is a circle.
    Returns the angles and the radius at each, for an outline of radius 1 at the flats."""
    step = 2 * math.pi / SIDES
    soft = 0.16 * step
    t = np.concatenate([
        np.linspace(-step / 2, -step / 2 + soft, 6),
        np.linspace(-step / 2 + soft, step / 2 - soft, per_side - 10)[1:-1],
        np.linspace(step / 2 - soft, step / 2, 6)[:-1],
    ])
    flat = 1 / np.cos(np.where(np.abs(t) > step / 2 - soft, step / 2 - soft, t))
    # The rounded edge: an arc that leaves both flats smoothly.
    over = np.clip((np.abs(t) - (step / 2 - soft)) / soft, 0, 1)
    flat = flat + math.tan(step / 2 - soft) * soft * (over - over * over / 2)
    angles = np.concatenate([t + k * step for k in range(SIDES)]) + math.pi / 2
    return angles, 1 + blend * (np.tile(flat, SIDES) - 1)


def faceted(name, profile, blends):
    """A lathe with the twelve-sided outline; `blends` maps r to how much of it."""
    pts, mats = profile.build(6)
    n = len(pts)
    a, _ = _section(0)
    k = len(a)
    ring = np.stack([_section(blends(r))[1] * r for r in pts[:, 0]])
    x = np.broadcast_to(pts[:, 1][:, None], (n, k))
    verts = np.stack([x, ring * np.cos(a), ring * np.sin(a)], axis=-1).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(k), indexing="ij")
    j2 = (j + 1) % k
    faces = np.stack([i * k + j, i * k + j2, (i + 1) * k + j2, (i + 1) * k + j], axis=-1)
    faces = faces.reshape(-1, 4)
    if np.sum((pts[1:, 0] + pts[:-1, 0]) ** 2 * np.diff(pts[:, 1])) < 0:
        faces = faces[:, ::-1]
    names = list(dict.fromkeys(mats))
    index = np.repeat([names.index(q) for q in mats], k)
    return mesh_object(name, verts, faces, names, index)


def end_plate_radius(diameter):
    return diameter * 0.285


def dumbbell(kg, label="", detail=False):
    """Centred on the grip; its outer faces look along +X and -X. Without a label the end
    plates are blank: the app writes the weight."""
    D, L = dumbbell_size(kg)
    half, R = L / 2, D / 2
    head = half - m.GRIP / 2 + 3
    x0, x1 = half - head, half
    handle = 14.0 if kg < 7 else 16.0 if kg < 42 else 17.0
    plate_r = end_plate_radius(D)
    e = min(9.0, head * 0.22)
    parts = [knurl("grip", -m.GRIP / 2 + 7, m.GRIP / 2 - 7, handle, 1.5, 0.45, "chrome_knurl",
                   7 if detail else 5)]
    for side in (1, -1):
        s = Profile(handle + 5.5, x0 + 1).to(R * 0.80, x0, "urethane", e * 0.8)
        s.to(R, x0 + head * 0.30, "urethane", 5.0).to(R, x1 - e * 0.6, "urethane", e)
        s.to(R * 0.90, x1, "urethane", 3.0).to(plate_r + 3.4, x1, "urethane", 0.8)
        s.to(plate_r + 2.4, x1 - 1.8, "urethane", 0.4).to(plate_r - 1, x1 - 1.8, "urethane")
        body = faceted("head", s, lambda r: float(np.clip((r / R - 0.62) / 0.2, 0, 1)))
        disc = Profile(plate_r, x1 - 2.4).to(plate_r, x1 - 0.3, "steel_plate", 0.7)
        disc.to(0.0, x1 - 0.3, "steel_plate")
        ring = Profile(handle - 0.5, m.GRIP / 2 - 8).to(handle + 2.4, m.GRIP / 2 - 8, "chrome", 0.8)
        ring.to(handle + 4.2, x0 + 2, "chrome")
        made = [body, lathe("plate", disc, 192), lathe("ring", ring, 128)]
        size = (R * 0.90 - plate_r) * 0.36
        if size > 5:
            word = letters("FITTIN", size, 0.9, ("urethane_letter", "urethane"), 1.2, bevel=0.25)
            mid = (R * 0.90 + plate_r + 3) / 2
            for angle in (math.pi / 2, -math.pi / 2):
                made.append(place("word", word, x1 + 0.4, mid, angle, arc=True))
        if label:
            number = letters(label, plate_r * (0.86 if len(label) < 3 else 0.62), 0.2,
                             ("engraved", "engraved"), bevel=0.04)
            made.append(place("number", number, x1 - 0.28))
        if side < 0:
            for ob in made:
                ob.rotation_euler = (0, 0, math.pi)
        parts += made
    return group(f"dumbbell_{kg:g}", parts)
