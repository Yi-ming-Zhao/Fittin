"""The materials: powder coat, cast texture, chrome, bare steel, brass, urethane.

Everything is procedural (object coordinates in units of 100 mm), so a part looks the same in
every picture and no texture file is needed.
"""

import os

import bpy

FONTS = {}
_font_files = {}


def srgb(hexa):
    out = []
    for i in (0, 2, 4):
        c = int(hexa[i : i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


# The colours of the IPF: 25 red, 20 blue, 15 yellow; then the maker's usual ones.
PAINTS = {
    "red": "A81F31",
    "blue": "0A4695",
    "yellow": "DDA600",
    "green": "24703A",
    "white": "DADCDC",
    "black": "242528",
    "iron": "4A4E52",
}


def use_fonts(**files):
    _font_files.update(files)


def font(name):
    if name not in FONTS:
        FONTS[name] = bpy.data.fonts.load(os.path.abspath(_font_files[name]))
    return FONTS[name]


class Nodes:
    """A small shorthand for shader nodes."""

    def __init__(self, name):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.tree = self.mat.node_tree
        self.bsdf = self.tree.nodes["Principled BSDF"]
        self._coords = None

    def add(self, kind, inputs=None, **props):
        node = self.tree.nodes.new(kind)
        for key, value in props.items():
            setattr(node, key, value)
        for key, value in (inputs or {}).items():
            self.link(value, node.inputs[key])
        return node

    def link(self, value, socket):
        if hasattr(value, "outputs"):
            value = value.outputs[0]
        if hasattr(value, "is_output"):
            self.tree.links.new(value, socket)
        else:
            socket.default_value = value

    def set(self, **inputs):
        for key, value in inputs.items():
            self.link(value, self.bsdf.inputs[key.replace("_", " ")])

    @property
    def coords(self):
        if self._coords is None:
            self._coords = self.add("ShaderNodeTexCoord").outputs["Object"]
        return self._coords

    def math(self, op, a, b=0.0, clamp=False):
        return self.add("ShaderNodeMath", {0: a, 1: b}, operation=op, use_clamp=clamp)

    def noise(self, scale, detail=2.0, rough=0.5, vector=None, distortion=0.0):
        node = self.add(
            "ShaderNodeTexNoise",
            {"Vector": vector or self.coords, "Scale": scale, "Detail": detail,
             "Roughness": rough, "Distortion": distortion},
        )
        return node.outputs["Fac"]

    def ramp(self, fac, lo, hi, a=0.0, b=1.0):
        node = self.add("ShaderNodeMapRange", {"Value": fac, "From Min": lo, "From Max": hi,
                                               "To Min": a, "To Max": b})
        node.interpolation_type = "SMOOTHSTEP"
        return node.outputs[0]

    def polar(self, radial, around):
        """Coordinates for turned or wiped surfaces: stretched along the turning direction."""
        s = self.add("ShaderNodeSeparateXYZ", {0: self.coords})
        y, z = s.outputs[1], s.outputs[2]
        angle = self.math("ARCTAN2", z, y)
        r = self.math("SQRT", self.math("ADD", self.math("MULTIPLY", y, y),
                                        self.math("MULTIPLY", z, z)))
        return self.add(
            "ShaderNodeCombineXYZ",
            {0: self.math("MULTIPLY", r, radial), 1: self.math("MULTIPLY", angle, around),
             2: self.math("MULTIPLY", s.outputs[0], radial)},
        )

    def bump(self, height, distance, strength=1.0, normal=None):
        inputs = {"Height": height, "Distance": distance, "Strength": strength}
        if normal is not None:
            inputs["Normal"] = normal
        return self.add("ShaderNodeBump", inputs)

    def mix(self, fac, a, b):
        node = self.add("ShaderNodeMix", data_type="RGBA")
        self.link(fac, node.inputs["Factor"])
        self.link(a, node.inputs[6])
        self.link(b, node.inputs[7])
        return node.outputs[2]


def _paint(name, hexa, cast):
    n = Nodes(name)
    base = srgb(hexa)
    dark = tuple(c * 0.72 for c in base[:3]) + (1.0,)
    light = tuple(min(1, c * 1.10 + 0.006) for c in base[:3]) + (1.0,)
    # Chalk and hands: soft swirls in the gloss and a little in the colour.
    swirl = n.noise(1.0, 5.0, 0.62, n.polar(2.4, 1.1), 0.7)
    n.set(Base_Color=n.mix(n.ramp(swirl, 0.3, 0.75, 0, 1), base, light))
    rough = 0.40 if cast else 0.33
    n.set(Roughness=n.ramp(swirl, 0.25, 0.8, rough - 0.05, rough + 0.12))
    n.set(Specular_IOR_Level=0.5, Coat_Weight=0.22, Coat_Roughness=0.16)
    if cast:
        # The skin of a casting under powder coat.
        grain = n.noise(62.0, 3.0, 0.6)
        big = n.noise(14.0, 2.0, 0.5)
        n.set(Normal=n.bump(grain, 0.006, 0.55, n.bump(big, 0.012, 0.25)))
        n.set(Base_Color=n.mix(n.ramp(grain, 0.28, 0.5, 0.45, 0.0), n.mix(
            n.ramp(swirl, 0.3, 0.75), base, light), dark))
    else:
        peel = n.noise(34.0, 2.0, 0.5)
        n.set(Normal=n.bump(peel, 0.003, 0.25))
    return n.mat


def _iron(name, hexa, cast):
    """Hammertone enamel on cast iron, for the lb plates."""
    n = Nodes(name)
    base = srgb(hexa)
    cells = n.add("ShaderNodeTexVoronoi", {"Vector": n.coords, "Scale": 40.0, "Randomness": 1.0},
                  feature="SMOOTH_F1")
    fleck = n.ramp(cells.outputs["Distance"], 0.1, 0.75, 1.0, 0.0)
    light = tuple(c * 1.5 for c in base[:3]) + (1.0,)
    dark = tuple(c * 0.8 for c in base[:3]) + (1.0,)
    n.set(Base_Color=n.mix(fleck, dark, light), Metallic=0.55)
    n.set(Roughness=n.ramp(n.noise(1.4, 4.0, 0.6), 0.3, 0.7, 0.30, 0.42))
    n.set(Coat_Weight=0.4, Coat_Roughness=0.14)
    height = n.ramp(cells.outputs["Distance"], 0.0, 0.8, 1.0, 0.0)
    n.set(Normal=n.bump(height, 0.007 if cast else 0.0035, 0.5))
    return n.mat


def _metal(name, colour, rough, spread=0.05, turned=0.0, pitch=0.0, cast=False):
    n = Nodes(name)
    n.set(Base_Color=(*colour, 1.0), Metallic=1.0)
    haze = n.noise(3.0, 5.0, 0.62, distortion=0.4)
    n.set(Roughness=n.ramp(haze, 0.3, 0.75, rough - spread / 2, rough + spread / 2))
    if turned:
        # Marks of the lathe: fine rings.
        lines = n.noise(1.0, 3.0, 0.7, n.polar(pitch, 0.35))
        n.set(Normal=n.bump(lines, 0.002, turned))
    if cast:
        n.set(Normal=n.bump(n.noise(40.0, 3.0, 0.6), 0.006, 0.35))
    return n.mat


def _satin(name, hexa, rough):
    """Brushed aluminium with a light anodised skin: the end plates that carry the weight."""
    mat = _metal(name, srgb(hexa)[:3], rough, 0.06, 0.4, 26.0)
    mat.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.62
    return mat


def _knurled(name, colour, rough):
    mat = _metal(name, colour, rough, 0.10)
    n = mat.node_tree
    high = n.nodes.new("ShaderNodeAttribute")
    high.attribute_name = "height"
    mix = n.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    n.links.new(high.outputs["Fac"], mix.inputs["Factor"])
    mix.inputs[6].default_value = (*(c * 0.16 for c in colour), 1.0)
    mix.inputs[7].default_value = (*(min(1.0, c * 1.45) for c in colour), 1.0)
    n.links.new(mix.outputs[2], n.nodes["Principled BSDF"].inputs["Base Color"])
    return mat


def _letter(name, hexa, rough=0.42):
    n = Nodes(name)
    n.set(Base_Color=srgb(hexa), Roughness=rough, Coat_Weight=0.1)
    n.set(Normal=n.bump(n.noise(60.0, 2.0), 0.003, 0.25))
    return n.mat


def _urethane(name, matte):
    n = Nodes(name)
    n.set(Base_Color=srgb("1B1C1E"), Coat_Weight=0.0)
    cloud = n.noise(2.2, 4.0, 0.6)
    n.set(Roughness=n.ramp(cloud, 0.3, 0.75, matte - 0.04, matte + 0.08))
    n.set(Normal=n.bump(n.noise(70.0, 2.0, 0.5), 0.0035, 0.3))
    return n.mat


def _build(name):
    if name.endswith("_cast") and name[:-5] in PAINTS:
        kind = name[:-5]
        return (_iron if kind == "iron" else _paint)(name, PAINTS[kind], True)
    if name in PAINTS:
        return (_iron if name == "iron" else _paint)(name, PAINTS[name], False)
    chrome = (0.80, 0.81, 0.83)
    return {
        "chrome": lambda: _metal(name, chrome, 0.10, 0.05),
        "chrome_sleeve": lambda: _metal(name, chrome, 0.13, 0.05, 0.35, 28.0),
        "chrome_turned": lambda: _metal(name, chrome, 0.13, 0.06, 0.30, 24.0),
        "chrome_cast": lambda: _metal(name, (0.80, 0.81, 0.83), 0.34, 0.08, cast=True),
        "chrome_satin": lambda: _metal(name, (0.66, 0.67, 0.69), 0.20, 0.08),
        "chrome_knurl": lambda: _knurled(name, (0.56, 0.57, 0.585), 0.24),
        "steel": lambda: _metal(name, (0.62, 0.62, 0.62), 0.26, 0.10, 0.4, 24.0),
        "steel_shaft": lambda: _metal(name, (0.56, 0.57, 0.58), 0.17, 0.10, 0.3, 30.0),
        "steel_knurl": lambda: _knurled(name, (0.40, 0.40, 0.405), 0.34),
        "steel_plate": lambda: _satin(name, "EDEFF0", 0.34),
        "brass": lambda: _metal(name, (0.80, 0.56, 0.22), 0.30, 0.08, 0.4, 30.0),
        "seal": lambda: _urethane(name, 0.42),
        "urethane": lambda: _urethane(name, 0.40),
        "urethane_letter": lambda: _urethane(name, 0.24),
        "letter_white": lambda: _letter(name, "F7F8F8"),
        "letter_black": lambda: _letter(name, "16171A"),
        "letter_dark": lambda: _letter(name, "1E2124", 0.35),
        "engraved": lambda: _letter(name, "1C1B1A", 0.6),
    }[name]()


def get(name):
    return bpy.data.materials.get(name) or _build(name)
