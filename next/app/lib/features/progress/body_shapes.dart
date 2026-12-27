/// The body of the muscle map, drawn in 1.6: from the front, the back and the side, with a
/// shape for each muscle that can be seen from there.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../bridge/core.dart';

enum BodySide { front, back, side }

/// A muscle as it is seen from one side.
class BodyRegion {
  const BodyRegion({required this.id, required this.muscle, required this.path});

  final String id;
  final Muscle muscle;
  final Path path;
}

/// The drawing of 120 × 320 in the middle of [size], as large as it can be.
class BodyFit {
  BodyFit(Size size)
    : scale = math.min(size.width / BodyShapes.width, size.height / BodyShapes.height) {
    offset = Offset(
      (size.width - BodyShapes.width * scale) / 2,
      (size.height - BodyShapes.height * scale) / 2,
    );
  }

  final double scale;
  late final Offset offset;

  Offset toDesign(Offset point) => (point - offset) / scale;

  Rect toCanvas(Rect rect) =>
      Rect.fromPoints(offset + rect.topLeft * scale, offset + rect.bottomRight * scale);
}

abstract final class BodyShapes {
  static const width = 120.0;
  static const height = 320.0;

  static List<BodyRegion> regions(BodySide side) => switch (side) {
    BodySide.front => _frontRegions,
    BodySide.back => _backRegions,
    BodySide.side => _sideRegions,
  };

  /// The muscle at [point], or the nearest one within a finger's width.
  static BodyRegion? regionAt(BodySide side, Offset point, Size size) {
    if (size.isEmpty) return null;
    final fit = BodyFit(size);
    BodyRegion? hit(Offset point) {
      final design = fit.toDesign(point);
      for (final region in regions(side).reversed) {
        if (region.path.contains(design)) return region;
      }
      return null;
    }

    if (hit(point) case final region?) return region;
    for (final far in [6.0, 12.0, 18.0]) {
      for (var turn = 0; turn < 8; turn++) {
        final near = hit(point + Offset.fromDirection(turn * math.pi / 4, far));
        if (near != null) return near;
      }
    }
    return null;
  }

  /// A round shape through the middles between its points: "54,30 53,41 …".
  static Path _shape(String text) {
    final points = [
      for (final pair in text.split(' '))
        if (pair.split(',') case [final x, final y]) Offset(double.parse(x), double.parse(y)),
    ];
    final start = (points.first + points.last) / 2;
    final path = Path()..moveTo(start.dx, start.dy);
    for (var i = 0; i < points.length; i++) {
      final a = points[i], middle = (a + points[(i + 1) % points.length]) / 2;
      path.quadraticBezierTo(a.dx, a.dy, middle.dx, middle.dy);
    }
    return path..close();
  }

  /// [left] and its mirror image on the right.
  static Path _sym(Path left) {
    final mirror = Float64List.fromList([
      -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, width, 0, 0, 1, //
    ]);
    return Path()
      ..addPath(left, Offset.zero)
      ..addPath(left.transform(mirror), Offset.zero);
  }

  static BodyRegion _r(String id, Muscle muscle, Path path) =>
      BodyRegion(id: id, muscle: muscle, path: path);

  static Path bodyPath(BodySide side) {
    if (side == BodySide.side) return _sideBody;
    return Path()
      ..addPath(_shape('50,5 60,2 70,5 72,17 68,29 63,34 57,34 52,29 48,17'), Offset.zero)
      ..addPath(
        _sym(
          _shape(
            '54,30 53,41 40,46 29,52 23,67 20,91 17,112 13,132 9,160 8,171 12,181 '
            '18,181 21,170 23,148 29,123 31,113 34,91 37,84 41,108 40,127 34,150 33,170 '
            '34,198 38,221 38,235 36,249 39,278 40,298 34,305 32,312 48,314 52,309 '
            '51,293 52,272 55,247 53,233 55,215 57,189 59,169 60,163 60,42',
          ),
        ),
        Offset.zero,
      );
  }

  static final _frontRegions = <BodyRegion>[
    _r('chest', const MuscleChest(), _sym(_shape('59,55 47,51 37,57 34,68 39,80 53,84 59,78'))),
    _r(
      'front-deltoids',
      const MuscleAnteriorDeltoids(),
      _sym(_shape('37,51 28,54 24,66 26,79 33,73 36,62')),
    ),
    _r(
      'side-deltoids',
      const MuscleLateralDeltoids(),
      _sym(_shape('26,56 22,64 21,78 25,82 28,74')),
    ),
    _r('biceps', const MuscleBiceps(), _sym(_shape('27,80 32,78 31,94 26,113 22,112 21,99'))),
    _r('triceps', const MuscleTriceps(), _sym(_shape('21,82 24,84 20,106 18,112 18,98'))),
    _r(
      'forearms',
      const MuscleForearms(),
      _sym(_shape('20,115 28,116 23,134 19,161 13,164 13,146 16,130')),
    ),
    _r('core', const MuscleCore(), _coreFront()),
    _r(
      'hip-flexors',
      const MuscleHipFlexors(),
      _sym(_shape('39,134 47,140 56,153 54,162 45,151 37,145')),
    ),
    _r(
      'quadriceps',
      const MuscleQuadriceps(),
      _sym(
        Path()
          ..addPath(_shape('38,157 46,157 44,187 42,208 40,220 35,204 34,177'), Offset.zero)
          ..addPath(_shape('47,160 53,168 52,193 49,214 44,215 45,192'), Offset.zero)
          ..addPath(_shape('53,194 55,210 53,224 47,226 47,216'), Offset.zero),
      ),
    ),
    _r('adductors', const MuscleAdductors(), _sym(_shape('50,152 58,163 56,184 52,198 49,183'))),
    _r('calves', const MuscleCalves(), _sym(_shape('40,239 44,239 42,260 42,281 39,270 37,251'))),
    _r(
      'tibialis',
      const MuscleTibialisAnterior(),
      _sym(_shape('48,235 52,239 50,260 47,287 43,296 45,270')),
    ),
  ];

  static Path _coreFront() {
    final path = Path();
    for (final y in [88.0, 101.0, 114.0]) {
      path.addPath(
        _sym(_shape('49,$y 58,${y - 1} 58,${y + 10} 49,${y + 11} 47,${y + 5}')),
        Offset.zero,
      );
    }
    path.addPath(_sym(_shape('48,128 58,126 58,142 54,150 49,142')), Offset.zero);
    path.addPath(_sym(_shape('37,85 44,91 46,118 43,134 38,124 40,104')), Offset.zero);
    return path;
  }

  static final _backRegions = <BodyRegion>[
    _r(
      'upper-back',
      const MuscleUpperBack(),
      _shape('60,35 49,44 36,52 42,66 51,76 60,95 69,76 78,66 84,52 71,44'),
    ),
    _r(
      'rear-deltoids',
      const MuscleRearDeltoids(),
      _sym(_shape('36,52 27,55 23,67 25,79 34,72 38,64')),
    ),
    _r(
      'side-deltoids',
      const MuscleLateralDeltoids(),
      _sym(_shape('24,59 20,72 21,82 25,79 27,67')),
    ),
    _r('rotator-cuff', const MuscleRotatorCuff(), _sym(_shape('39,65 50,72 48,84 37,79'))),
    _r('lats', const MuscleLats(), _sym(_shape('36,80 49,85 57,99 53,117 43,137 38,123 40,104'))),
    _r('triceps', const MuscleTriceps(), _sym(_shape('27,78 32,80 31,95 25,114 20,113 20,97'))),
    _r(
      'forearms',
      const MuscleForearms(),
      _sym(_shape('20,116 28,118 22,139 19,162 13,165 13,148 16,130')),
    ),
    _r(
      'lower-back',
      const MuscleLowerBack(),
      _sym(_shape('57,99 59,110 58,145 50,150 46,136 52,116')),
    ),
    _r(
      'glutes',
      const MuscleGlutes(),
      _sym(_shape('46,140 56,149 59,156 58,175 45,180 35,170 35,154 39,145')),
    ),
    _r(
      'hamstrings',
      const MuscleHamstrings(),
      _sym(
        Path()
          ..addPath(_shape('36,177 44,181 44,204 42,226 38,228 35,204'), Offset.zero)
          ..addPath(_shape('47,180 55,177 54,204 51,227 47,223 45,202'), Offset.zero),
      ),
    ),
    _r('adductors', const MuscleAdductors(), _sym(_shape('56,175 58,178 56,201 52,207'))),
    _r(
      'calves',
      const MuscleCalves(),
      _sym(
        Path()
          ..addPath(_shape('41,236 46,242 44,263 41,274 37,261 37,246'), Offset.zero)
          ..addPath(_shape('48,234 53,242 51,261 47,274 45,261'), Offset.zero),
      ),
    ),
  ];

  static final _sideBody = _shape(
    '58,3 71,6 75,15 81,22 75,25 73,32 65,35 66,43 75,51 79,67 83,75 77,89 '
    '77,113 75,133 78,151 80,164 78,187 75,210 74,225 77,240 75,262 72,291 '
    '77,304 87,308 87,313 65,314 62,301 61,280 59,260 57,239 58,227 53,211 '
    '47,187 43,170 43,151 47,133 49,114 45,99 43,114 40,139 37,164 34,180 '
    '27,178 26,171 29,153 31,131 34,105 35,82 37,63 43,52 52,45 56,34 50,26 '
    '48,15 51,6',
  );

  static final _sideRegions = <BodyRegion>[
    _r('chest', const MuscleChest(), _shape('65,52 75,58 79,72 75,81 67,75 63,65')),
    _r('front-deltoids', const MuscleAnteriorDeltoids(), _shape('57,51 64,54 65,67 58,77 54,69')),
    _r(
      'side-deltoids',
      const MuscleLateralDeltoids(),
      _shape('49,51 56,51 57,66 52,79 45,77 43,64'),
    ),
    _r('rear-deltoids', const MuscleRearDeltoids(), _shape('43,54 49,55 44,70 43,80 38,74 38,62')),
    _r('biceps', const MuscleBiceps(), _shape('51,78 55,82 52,99 47,116 42,111 44,96')),
    _r('triceps', const MuscleTriceps(), _shape('38,79 44,81 45,96 40,117 35,111 35,94')),
    _r(
      'forearms',
      const MuscleForearms(),
      _shape('35,116 44,116 40,136 35,162 30,169 29,158 32,137'),
    ),
    _r('lats', const MuscleLats(), _shape('53,78 62,80 65,101 61,119 51,132 50,113')),
    _r('core', const MuscleCore(), _shape('68,82 76,85 75,110 72,131 62,143 62,125 66,106')),
    _r('lower-back', const MuscleLowerBack(), _shape('49,115 53,123 50,144 46,146')),
    _r('glutes', const MuscleGlutes(), _shape('49,140 60,143 66,154 64,171 52,179 45,174 43,159')),
    _r('hip-flexors', const MuscleHipFlexors(), _shape('69,137 75,142 78,155 72,165 65,156')),
    _r(
      'quadriceps',
      const MuscleQuadriceps(),
      _shape('69,161 77,166 77,185 71,211 68,226 62,223 62,206 65,183'),
    ),
    _r('hamstrings', const MuscleHamstrings(), _shape('49,179 60,180 63,201 61,222 57,218 52,201')),
    _r('calves', const MuscleCalves(), _shape('61,235 69,242 68,260 63,276 60,266 57,249')),
    _r(
      'tibialis',
      const MuscleTibialisAnterior(),
      _shape('72,234 76,241 73,263 70,288 66,295 68,270'),
    ),
  ];
}
