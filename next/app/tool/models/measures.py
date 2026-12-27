"""The measures of the equipment, in millimetres and kilograms (sources: README.md).

Plain data: read by Blender (shapes.py) and by the packer that writes the Dart table.
"""

from dataclasses import dataclass

STEEL = 7.85e-6  # kg per mm3

# ---- The bar: IPF powerlifting competition bar, 20 kg ----

BAR_LENGTH = 2200.0
SHAFT_R = 14.5
FLANGE_W = 12.0
FLANGE_R = 40.5
SLEEVE_L = 433.0
SLEEVE_R = 25.0
HALF_SHAFT = BAR_LENGTH / 2 - SLEEVE_L - FLANGE_W  # 655: 1310 between the collar faces

# From the middle of the bar outward: centre knurl, smooth, knurl, ring mark, knurl.
CENTRE_KNURL = 60.0
SMOOTH_TO = 220.0
RING_FROM, RING_TO = 405.0, 410.0  # 81 cm between the marks
KNURL_TO = 646.0
KNURL_PITCH = 1.5

# ---- Plates ----


@dataclass(frozen=True)
class Plate:
    unit: str
    weight: float
    diameter: float
    thickness: float
    paint: str  # a paint of materials.PAINTS, or "chrome"
    letters: str  # "white", "black" or "dark" (chrome plates)
    hub: float  # radius of the raised hub
    lip: float  # width of the raised rim
    hole: float = 25.2

    @property
    def key(self) -> str:
        return f"{self.unit}{self.weight:g}".replace(".", "_")

    @property
    def label(self) -> str:
        return f"{self.weight:g}"

    @property
    def radius(self) -> float:
        return self.diameter / 2

    @property
    def mass(self) -> float:
        return self.weight * (1 if self.unit == "kg" else 0.45359237)


KG = [
    Plate("kg", 50, 450, 45.5, "green", "white", 74, 20),
    Plate("kg", 25, 450, 27, "red", "white", 74, 20),
    Plate("kg", 20, 450, 20, "blue", "white", 74, 20),
    Plate("kg", 15, 400, 19, "yellow", "white", 65, 18),
    Plate("kg", 10, 325, 19, "green", "white", 60, 15),
    Plate("kg", 5, 228, 20, "white", "black", 42, 12),
    Plate("kg", 2.5, 190, 15, "black", "white", 35, 9),
    Plate("kg", 1.25, 160, 12, "chrome", "dark", 30, 8),
    Plate("kg", 1, 150, 11, "chrome", "dark", 30, 7.5),
    Plate("kg", 0.5, 134, 8, "chrome", "dark", 29, 7),
    Plate("kg", 0.25, 112, 7, "chrome", "dark", 28.5, 6),
]

LB = [
    Plate("lb", 55, 450, 25, "iron", "white", 74, 20),
    Plate("lb", 45, 450, 20.5, "iron", "white", 74, 20),
    Plate("lb", 35, 400, 20, "iron", "white", 65, 18),
    Plate("lb", 25, 325, 21, "iron", "white", 60, 15),
    Plate("lb", 10, 228, 19, "iron", "white", 42, 12),
    Plate("lb", 5, 190, 14, "iron", "white", 35, 9),
    Plate("lb", 2.5, 160, 11, "iron", "white", 30, 8),
    Plate("lb", 1.25, 134, 8.5, "iron", "white", 29, 7),
    Plate("lb", 1, 134, 7, "iron", "white", 29, 7),
    Plate("lb", 0.5, 112, 6, "iron", "white", 28.5, 6),
]

PLATES = {p.key: p for p in KG + LB}

# ---- The 2.5 kg collar: hexagon, knurled ring on the plate's side, screw with a T lever ----

COLLAR_W = 70.0
COLLAR_FLATS = 94.0  # across the flats
COLLAR_RING_R = 44.0
COLLAR_RING_W = 26.0
COLLAR_LEVER = 100.0

# ---- Dumbbells: (from kg, head diameter, overall length); the grip is 130 mm ----

GRIP = 130.0
DUMBBELLS = [
    (0, 82, 190),
    (4, 104, 236),
    (7, 136, 252),
    (10, 152, 254),
    (14, 170, 268),
    (18, 170, 298),
    (23, 180, 322),
    (28, 180, 352),
    (34, 190, 366),
    (42, 200, 400),
    (52, 206, 440),
    (64, 214, 482),
    (80, 226, 520),
]
