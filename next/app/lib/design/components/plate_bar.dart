/// The loaded barbell, put together from rendered parts of the equipment of IPF meets
/// (tool/models, DESIGN.md §3 and 4.3b), with a caption "Per side 20 · 15 · 2.5". It draws
/// what the core's [Plates] says and computes nothing.
///
/// Two views: on the stage one sleeve close up as a loader sees it, in lists the whole bar from
/// the front in its true proportions. A load that changes slides the old plates off and the new
/// ones on; plates that stay do not move.
library;

import 'dart:async';

import 'package:fittin_api/fittin_api.dart' show Plates, PlateCount, WeightUnitKg;
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';
import 'equipment_images.dart';
import 'equipment_painter.dart';

class PlateBar extends StatefulWidget {
  const PlateBar({
    super.key,
    required this.plates,
    this.compact = false,
    this.stage = false,
    this.caption = true,
    double? height,
  }) : assert(!(compact && stage)),
       _height = height;

  final Plates plates;

  /// The whole bar from the front, 64 px, for lists and low cards.
  final bool compact;

  /// The big drawing of the session card and the "why" sheet: 170 px instead of 96.
  final bool stage;
  final bool caption;
  final double? _height;

  /// The height of the drawing (the caption is below it).
  double get height => _height ?? (compact ? 64 : (stage ? 170 : 96));

  @override
  State<PlateBar> createState() => _PlateBarState();
}

class _PlateBarState extends State<PlateBar> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this, duration: Motion.card, value: 1);

  /// The plates before the last change, while they move.
  List<DrawnPlate>? _before;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PlateBar old) {
    super.didUpdateWidget(old);
    _load();
    final before = _flat(old.plates), after = _flat(widget.plates);
    if (_same(before, after)) return;
    _before = before;
    // Off and on again takes a little longer than on only.
    final changes = before.isNotEmpty && !_same(before, after.take(before.length).toList());
    _slide.duration = Motion.of(context, changes ? Motion.route : Motion.card);
    _slide.forward(from: 0);
  }

  void _load() {
    final images = EquipmentImages.instance;
    for (final unit in {_unit(widget.plates), for (final p in _flat(widget.plates)) p.unit}) {
      unawaited(
        images.load(EquipmentImages.bar(unit, stage: !widget.compact, front: widget.compact)),
      );
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final plates = widget.plates;
    final unit = _unit(plates);
    final bar = DrawnPlate.number(plates.bar.value);
    final caption = plates.perSide.isEmpty
        ? '${s.t('emptyBar')} · $bar $unit'
        : '${s.t(plates.bothSides ? 'perSideShort' : 'onTheBar')} ${plates.perSide.map(_count).join(' · ')}';
    final semantic = plates.perSide.isEmpty
        ? caption
        : '$caption $unit, ${s.t('barLabel', {'w': '$bar $unit'})}';
    final flat = _flat(plates);
    return Semantics(
      image: true,
      label: semantic,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: widget.height,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _slide,
                builder: (context, _) {
                  final load = BarLoad(flat, before: _before, progress: _slide.value);
                  return CustomPaint(
                    size: Size.infinite,
                    painter: widget.compact
                        ? FrontPainter(
                            images: EquipmentImages.instance,
                            load: load,
                            bothSides: plates.bothSides,
                          )
                        : StagePainter(
                            images: EquipmentImages.instance,
                            load: load,
                            floorShadow: t.shadowStrong,
                            labelStyle: type.label.copyWith(fontWeight: FontWeight.w700),
                          ),
                  );
                },
              ),
            ),
          ),
          if (widget.caption) ...[
            const SizedBox(height: Space.x2),
            Text(
              caption,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.label.copyWith(
                color: t.fgMuted,
                fontFeatures: type.numInline.fontFeatures,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _unit(Plates plates) => plates.bar.unit is WeightUnitKg ? 'kg' : 'lb';

  static bool _same(List<DrawnPlate> a, List<DrawnPlate> b) =>
      a.length == b.length && Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

  /// One entry per plate, from the inside out: the core lists the heaviest first.
  static List<DrawnPlate> _flat(Plates plates) => [
    for (final count in plates.perSide)
      for (var i = 0; i < count.count; i++)
        DrawnPlate(count.plate.value, count.plate.unit is WeightUnitKg ? 'kg' : 'lb'),
  ];

  static String _count(PlateCount count) => count.count == 1
      ? DrawnPlate.number(count.plate.value)
      : '${DrawnPlate.number(count.plate.value)} × ${count.count}';
}
