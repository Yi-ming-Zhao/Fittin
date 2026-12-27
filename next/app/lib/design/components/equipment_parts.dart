// Written by tool/models/pack.py from the Blender models; do not edit by hand.

import 'dart:ui' show Offset;

/// One rendered part: its picture and where the bar's axis meets the part's back on it.
typedef EquipmentPart = ({double w, double h, Offset at});

/// A plate as it is made: diameter and thickness in mm.
typedef PlateMeasure = ({double diameter, double thickness});

/// A dumbbell size: used from `kg` on; head and length in mm, pixels per mm.
typedef BellMeasure = ({double kg, double diameter, double length, double px, EquipmentPart part});

abstract final class EquipmentParts {
  static const stagePx = 1.12;
  static const stageAxis = Offset(0.766, 0.123);
  static const stageAzimuth = 50.0, stageElevation = 11.0;
  static const stage = <String, EquipmentPart>{
    'bar': (w: 1203, h: 237, at: Offset(811.228, 146.789)),
    'blank_kg': (w: 184, h: 262, at: Offset(83.444, 129.231)),
    'blank_lb': (w: 184, h: 262, at: Offset(83.444, 129.231)),
    'collar_black': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_blue': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_chrome': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_green': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_iron': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_red': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_white': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'collar_yellow': (w: 153, h: 151, at: Offset(33.515, 82.779)),
    'kg0_25': (w: 92, h: 132, at: Offset(42.746, 65.076)),
    'kg0_5': (w: 108, h: 156, at: Offset(50.584, 77.279)),
    'kg1': (w: 122, h: 174, at: Offset(56.099, 86.099)),
    'kg10': (w: 253, h: 369, at: Offset(118.442, 183.167)),
    'kg15': (w: 307, h: 453, at: Offset(145.439, 224.849)),
    'kg1_25': (w: 130, h: 185, at: Offset(59.618, 91.632)),
    'kg20': (w: 344, h: 508, at: Offset(163.356, 252.614)),
    'kg25': (w: 349, h: 509, at: Offset(163.134, 252.548)),
    'kg2_5': (w: 153, h: 219, at: Offset(70.173, 108.233)),
    'kg5': (w: 184, h: 262, at: Offset(83.444, 129.231)),
    'kg50': (w: 365, h: 512, at: Offset(163.134, 252.548)),
    'lb0_5': (w: 91, h: 131, at: Offset(42.828, 65.101)),
    'lb1': (w: 108, h: 156, at: Offset(50.665, 77.303)),
    'lb10': (w: 183, h: 262, at: Offset(83.526, 129.255)),
    'lb1_25': (w: 109, h: 156, at: Offset(50.543, 77.267)),
    'lb25': (w: 255, h: 369, at: Offset(118.279, 183.118)),
    'lb2_5': (w: 129, h: 185, at: Offset(59.699, 91.657)),
    'lb35': (w: 308, h: 453, at: Offset(145.358, 224.825)),
    'lb45': (w: 344, h: 508, at: Offset(163.315, 252.602)),
    'lb5': (w: 153, h: 219, at: Offset(70.254, 108.257)),
    'lb55': (w: 348, h: 509, at: Offset(163.134, 252.548)),
    'sleeve_black': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_blue': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_chrome': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_green': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_iron': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_red': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_white': (w: 266, h: 98, at: Offset(20.998, 30.756)),
    'sleeve_yellow': (w: 266, h: 98, at: Offset(20.998, 30.756)),
  };

  static const frontPx = 0.62;
  static const frontAxis = Offset(1, 0);
  static const frontAzimuth = 90.0, frontElevation = 0.0;
  static const front = <String, EquipmentPart>{
    'bar': (w: 1370, h: 57, at: Offset(1098.539, 28.11)),
    'blank_kg': (w: 19, h: 148, at: Offset(3, 73.68)),
    'blank_lb': (w: 19, h: 148, at: Offset(3, 73.68)),
    'collar': (w: 52, h: 82, at: Offset(3, 48.88)),
    'kg0_25': (w: 11, h: 76, at: Offset(3, 37.72)),
    'kg0_5': (w: 11, h: 90, at: Offset(3, 44.54)),
    'kg1': (w: 13, h: 99, at: Offset(3, 49.5)),
    'kg10': (w: 18, h: 208, at: Offset(3, 103.75)),
    'kg15': (w: 18, h: 254, at: Offset(3, 127)),
    'kg1_25': (w: 14, h: 106, at: Offset(3, 52.6)),
    'kg20': (w: 19, h: 285, at: Offset(3, 142.5)),
    'kg25': (w: 23, h: 285, at: Offset(3, 142.5)),
    'kg2_5': (w: 16, h: 124, at: Offset(3, 61.9)),
    'kg5': (w: 19, h: 148, at: Offset(3, 73.68)),
    'kg50': (w: 35, h: 285, at: Offset(3, 142.5)),
    'lb0_5': (w: 10, h: 76, at: Offset(3, 37.72)),
    'lb1': (w: 11, h: 90, at: Offset(3, 44.54)),
    'lb10': (w: 18, h: 148, at: Offset(3, 73.68)),
    'lb1_25': (w: 12, h: 90, at: Offset(3, 44.54)),
    'lb25': (w: 20, h: 208, at: Offset(3, 103.75)),
    'lb2_5': (w: 13, h: 106, at: Offset(3, 52.6)),
    'lb35': (w: 19, h: 254, at: Offset(3, 127)),
    'lb45': (w: 19, h: 285, at: Offset(3, 142.5)),
    'lb5': (w: 15, h: 124, at: Offset(3, 61.9)),
    'lb55': (w: 22, h: 285, at: Offset(3, 142.5)),
  };

  static const plates = <String, PlateMeasure>{
    'kg50': (diameter: 450, thickness: 45.5),
    'kg25': (diameter: 450, thickness: 27),
    'kg20': (diameter: 450, thickness: 20),
    'kg15': (diameter: 400, thickness: 19),
    'kg10': (diameter: 325, thickness: 19),
    'kg5': (diameter: 228, thickness: 20),
    'kg2_5': (diameter: 190, thickness: 15),
    'kg1_25': (diameter: 160, thickness: 12),
    'kg1': (diameter: 150, thickness: 11),
    'kg0_5': (diameter: 134, thickness: 8),
    'kg0_25': (diameter: 112, thickness: 7),
    'lb55': (diameter: 450, thickness: 25),
    'lb45': (diameter: 450, thickness: 20.5),
    'lb35': (diameter: 400, thickness: 20),
    'lb25': (diameter: 325, thickness: 21),
    'lb10': (diameter: 228, thickness: 19),
    'lb5': (diameter: 190, thickness: 14),
    'lb2_5': (diameter: 160, thickness: 11),
    'lb1_25': (diameter: 134, thickness: 8.5),
    'lb1': (diameter: 134, thickness: 7),
    'lb0_5': (diameter: 112, thickness: 6),
  };

  static const bellAzimuth = 42.0, bellElevation = 17.0;
  static const bells = <BellMeasure>[
    (
      kg: 0,
      diameter: 82,
      length: 190,
      px: 3.37,
      part: (w: 620, h: 412, at: Offset(309.857, 205.693)),
    ),
    (
      kg: 4,
      diameter: 104,
      length: 236,
      px: 2.677,
      part: (w: 616, h: 412, at: Offset(307.796, 205.823)),
    ),
    (
      kg: 7,
      diameter: 136,
      length: 252,
      px: 2.189,
      part: (w: 578, h: 415, at: Offset(288.921, 207.242)),
    ),
    (
      kg: 10,
      diameter: 152,
      length: 254,
      px: 2.019,
      part: (w: 560, h: 416, at: Offset(279.716, 207.869)),
    ),
    (
      kg: 14,
      diameter: 170,
      length: 268,
      px: 1.835,
      part: (w: 550, h: 417, at: Offset(274.97, 208.332)),
    ),
    (
      kg: 18,
      diameter: 170,
      length: 298,
      px: 1.78,
      part: (w: 570, h: 417, at: Offset(284.732, 208.014)),
    ),
    (
      kg: 23,
      diameter: 180,
      length: 322,
      px: 1.671,
      part: (w: 574, h: 417, at: Offset(286.946, 208.097)),
    ),
    (
      kg: 28,
      diameter: 180,
      length: 352,
      px: 1.626,
      part: (w: 592, h: 416, at: Offset(295.535, 207.813)),
    ),
    (
      kg: 34,
      diameter: 190,
      length: 366,
      px: 1.548,
      part: (w: 589, h: 416, at: Offset(294.33, 207.995)),
    ),
    (
      kg: 42,
      diameter: 200,
      length: 400,
      px: 1.453,
      part: (w: 597, h: 416, at: Offset(298.256, 207.993)),
    ),
    (
      kg: 52,
      diameter: 206,
      length: 440,
      px: 1.38,
      part: (w: 610, h: 416, at: Offset(304.95, 207.836)),
    ),
    (
      kg: 64,
      diameter: 214,
      length: 482,
      px: 1.304,
      part: (w: 622, h: 416, at: Offset(310.512, 207.734)),
    ),
    (
      kg: 80,
      diameter: 226,
      length: 520,
      px: 1.226,
      part: (w: 626, h: 416, at: Offset(312.936, 207.773)),
    ),
  ];
}
