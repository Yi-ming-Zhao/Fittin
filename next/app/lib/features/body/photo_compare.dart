/// Two photos in one frame, one over the other, and a line between them that a finger
/// moves: the way to see what changed.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_strings.dart';
import 'photos.dart';

class PhotoCompare extends StatefulWidget {
  const PhotoCompare({super.key, required this.before, required this.after, required this.unit});

  final PhotoCard before, after;

  /// Of the weights: kg or lb.
  final String unit;

  @override
  State<PhotoCompare> createState() => _PhotoCompareState();
}

class _PhotoCompareState extends State<PhotoCompare> {
  /// How much of the width shows the photo before.
  double _share = 0.5;

  void _move(double share) => setState(() => _share = share.clamp(0.04, 0.96));

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final w = BodyStrings(context.s);
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          return Semantics(
            label: w.drag,
            slider: true,
            value: '${(_share * 100).round()}%',
            increasedValue: '${((_share + 0.1).clamp(0.04, 0.96) * 100).round()}%',
            decreasedValue: '${((_share - 0.1).clamp(0.04, 0.96) * 100).round()}%',
            onIncrease: () => _move(_share + 0.1),
            onDecrease: () => _move(_share - 0.1),
            child: GestureDetector(
              key: const Key('photo-compare'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (down) => _move(down.localPosition.dx / width),
              onHorizontalDragStart: (drag) {
                HapticFeedback.selectionClick();
                _move(drag.localPosition.dx / width);
              },
              onHorizontalDragUpdate: (drag) => _move(drag.localPosition.dx / width),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PhotoImage(photo: widget.after),
                  ClipRect(
                    clipper: _Left(_share),
                    child: PhotoImage(photo: widget.before),
                  ),
                  // Dark at the bottom, so that the words can be read on any photo.
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 96,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000000), Color(0xB3000000)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: Space.x4,
                    right: Space.x4,
                    bottom: Space.x3,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: _Caption(widget.before, widget.unit, end: false)),
                        const SizedBox(width: Space.x3),
                        Expanded(child: _Caption(widget.after, widget.unit, end: true)),
                      ],
                    ),
                  ),
                  Positioned(
                    left: width * _share - 24,
                    top: 0,
                    bottom: 0,
                    width: 48,
                    child: IgnorePointer(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(width: 1.5, color: t.accent),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: t.accent,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: t.shadowSoft, blurRadius: 12)],
                            ),
                          ),
                          RotatedBox(
                            quarterTurns: 1,
                            child: Icon(Icons.unfold_more_rounded, size: 22, color: t.accentInk),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Left extends CustomClipper<Rect> {
  const _Left(this.share);

  final double share;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * share, size.height);

  @override
  bool shouldReclip(_Left old) => old.share != share;
}

/// The date and the weight on the photo. White in every palette: it stands on the shade.
class _Caption extends StatelessWidget {
  const _Caption(this.photo, this.unit, {required this.end});

  final PhotoCard photo;
  final String unit;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    const ink = Color(0xFFFFFFFF);
    const quiet = Color(0xCCFFFFFF);
    final day = DateTime.fromMillisecondsSinceEpoch(photo.at.round());
    final weight = photo.weight;
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (weight != null)
          BigNum(
            number(weight),
            unit: unit,
            size: NumSize.inline,
            color: ink,
            unitColor: quiet,
            align: end ? Alignment.centerRight : Alignment.centerLeft,
          ),
        Text(
          shortDateText(context.s, day),
          style: type.label.copyWith(color: quiet),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
