"""Turns the renders of render.py into the app's images and writes their table in Dart.

    python3 pack.py RENDERS

Needs Pillow and numpy. Writes assets/equipment/*.webp and
lib/design/components/equipment_parts.dart.
"""

import glob
import json
import os
import sys

import numpy as np
from PIL import Image

import measures as m

APP = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
ASSETS = f"{APP}/assets/equipment"
TABLE = f"{APP}/lib/design/components/equipment_parts.dart"
STRIP = 260.0  # mm of sleeve that mirror a plate


def read(path):
    """8 bits, straight alpha; Pillow reads Blender's 16-bit PNG as 8-bit RGBA."""
    return np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255


def write(name, pixels, quality):
    image = Image.fromarray((np.clip(pixels, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    path = f"{ASSETS}/{name}.webp"
    image.save(path, "WEBP", quality=quality, alpha_quality=92, method=6, exact=False)
    return os.path.getsize(path)


def axis(sheet):
    """The bar's axis on the picture, in pixels per mm: (right, down)."""
    a, e = (np.radians(v) for v in sheet["angles"])
    return np.array([np.sin(a), np.cos(a) * np.sin(e)]) * sheet["px"]


def fade_out(pixels, part, sheet):
    """The mirrored colour dies away along the sleeve instead of ending at an edge."""
    d = axis(sheet)
    y, x = np.mgrid[0 : pixels.shape[0], 0 : pixels.shape[1]]
    along = ((x - part["ax"]) * d[0] + (y - part["ay"]) * d[1]) / (d @ d)
    k = np.clip((STRIP - 25 - along) / 110, 0, 1)
    out = pixels.copy()
    out[..., 3] *= k * k * (3 - 2 * k)
    return out


def number(v):
    text = f"{v:.3f}".rstrip("0").rstrip(".")
    return text if text not in ("", "-0") else "0"


def real(v):
    """A double for Dart."""
    text = number(v)
    return text if "." in text else text + ".0"


def main():
    source = sys.argv[1]
    os.makedirs(ASSETS, exist_ok=True)
    for old in glob.glob(f"{ASSETS}/*.webp"):
        os.remove(old)
    total = 0
    rows = {}
    for view, quality in (("stage", 88), ("front", 90)):
        sheet = json.load(open(f"{source}/{view}.json"))
        for name, part in sorted(sheet["parts"].items()):
            pixels = read(f"{source}/{view}_{name}.png")
            if name.startswith("sleeve_"):
                pixels = fade_out(pixels, part, sheet)
            total += write(f"{view}_{name}", pixels, quality)
            rows.setdefault(view, []).append((name, part))
        rows[view + "_px"] = sheet["px"]
        rows[view + "_axis"] = axis(sheet) / sheet["px"]
        rows[view + "_angles"] = sheet["angles"]
    bells = []
    for i, (kg, diameter, length) in enumerate(m.DUMBBELLS):
        sheet = json.load(open(f"{source}/bell{i}.json"))
        total += write(f"bell_{i}", read(f"{source}/bell{i}_bell.png"), 86)
        bells.append((i, kg, diameter, length, sheet))
    with open(TABLE, "w") as f:
        f.write(dart(rows, bells))
    print(f"{len(os.listdir(ASSETS))} images, {total / 1024:.0f} kB")


def dart(rows, bells):
    out = [
        "// Written by tool/models/pack.py from the Blender models; do not edit by hand.",
        "",
        "import 'dart:ui' show Offset;",
        "",
        "/// One rendered part: its picture and where the bar's axis meets the part's back on it.",
        "typedef EquipmentPart = ({double w, double h, Offset at});",
        "",
        "/// A plate as it is made: diameter and thickness in mm.",
        "typedef PlateMeasure = ({double diameter, double thickness});",
        "",
        "/// A dumbbell size: used from `kg` on; head and length in mm, pixels per mm.",
        "typedef BellMeasure = ({double kg, double diameter, double length, double px, "
        "EquipmentPart part});",
        "",
        "abstract final class EquipmentParts {",
    ]
    for view in ("stage", "front"):
        a = rows[view + "_axis"]
        az, el = rows[view + "_angles"]
        out += [
            f"  static const {view}Px = {real(rows[view + '_px'])};",
            f"  static const {view}Axis = Offset({number(a[0])}, {number(a[1])});",
            f"  static const {view}Azimuth = {real(az)}, {view}Elevation = {real(el)};",
            f"  static const {view} = <String, EquipmentPart>{{",
        ]
        for name, p in rows[view]:
            out.append(
                f"    '{name}': (w: {p['w']}, h: {p['h']}, "
                f"at: Offset({number(p['ax'])}, {number(p['ay'])})),"
            )
        out += ["  };", ""]
    out.append("  static const plates = <String, PlateMeasure>{")
    for key, p in m.PLATES.items():
        out.append(
            f"    '{key}': (diameter: {number(p.diameter)}, thickness: {number(p.thickness)}),"
        )
    az, el = bells[0][4]["angles"]
    out += ["  };", "", f"  static const bellAzimuth = {real(az)}, bellElevation = {real(el)};",
            "  static const bells = <BellMeasure>["]
    for _, kg, diameter, length, sheet in bells:
        p = sheet["parts"]["bell"]
        out.append(
            f"    (kg: {number(kg)}, diameter: {number(diameter)}, length: {number(length)}, "
            f"px: {number(sheet['px'])}, part: (w: {p['w']}, h: {p['h']}, "
            f"at: Offset({number(p['ax'])}, {number(p['ay'])}))),"
        )
    out += ["  ];", "}", ""]
    return "\n".join(out)


main()
