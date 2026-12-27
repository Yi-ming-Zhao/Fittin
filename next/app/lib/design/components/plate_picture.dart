/// One plate as it stands on the floor: the rendered plate of the bar drawings
/// (tool/models). Its number is too small to read in a grid, so it is written beside it.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'equipment_images.dart';
import 'equipment_painter.dart';
import 'equipment_parts.dart';

class PlatePicture extends StatefulWidget {
  const PlatePicture({
    super.key,
    required this.weight,
    required this.unit,
    this.size = 68,
    this.missing = false,
  });

  final double weight;

  /// `kg` or `lb`.
  final String unit;

  /// The height of the largest plate. Small plates are smaller, but less so than they are.
  final double size;

  /// The gym has none.
  final bool missing;

  @override
  State<PlatePicture> createState() => _PlatePictureState();
}

class _PlatePictureState extends State<PlatePicture> {
  DrawnPlate get _plate => DrawnPlate(widget.weight, widget.unit);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PlatePicture old) {
    super.didUpdateWidget(old);
    _load();
  }

  void _load() => unawaited(EquipmentImages.instance.load(['stage_${_plate.part}']));

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.missing ? 0.2 : 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        builder: (context, shown, _) => CustomPaint(
          size: Size(widget.size * 0.8, widget.size),
          painter: _PlatePainter(EquipmentImages.instance, _plate, shown),
        ),
      ),
    ),
  );
}

class _PlatePainter extends CustomPainter {
  _PlatePainter(this.images, this.plate, this.shown) : super(repaint: images);

  final EquipmentImages images;
  final DrawnPlate plate;
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    final part = EquipmentParts.stage[plate.part], image = images['stage_${plate.part}'];
    if (part == null || image == null) return;
    // 450 mm fill the height above a little floor.
    const floor = 4.0;
    final height = (size.height - floor) * math.pow(plate.diameter / 450, 0.65);
    final scale = height / part.h;
    final width = part.w * scale;
    final at = Offset((size.width - width) / 2, size.height - floor - height);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2 + width * 0.06, size.height - floor),
        width: width * 0.72,
        height: floor * 1.5,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, 0.4 * shown)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      at & Size(width, height),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, shown),
    );
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.plate != plate || old.shown != shown;
}
