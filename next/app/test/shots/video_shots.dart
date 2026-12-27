import 'dart:async';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shots.dart';

/// The video of a set: the row in the sheet of the set, the player, the line in the record.
/// The picture of the video is a drawing, made for this.
void main() => shots('video', (s) async {
  final app = s.app;
  app.phone.players.picture = () => const CustomPaint(painter: _Squat(), size: Size.infinite);
  await app.tap(find.byKey(const Key('start-day')));
  final view = app.session.view!;
  final set = view.entries.first.sets.firstWhere((set) => set.role is RoleWork);
  app.session.pick(set.id);
  await app.settle();
  await app.tap(find.byKey(const Key('done')));
  await app.tap(find.byKey(const Key('dock-more')));
  await s.picture('row-empty', tall: 1200);
  await app.tap(find.byKey(const Key('set-video')));
  await s.picture('add');
  await app.tap(find.byKey(const Key('video-camera')));
  await s.picture('row', tall: 1200);
  await app.tap(find.byKey(const Key('set-video')));
  await s.picture('player');
  final player = app.phone.players.all.last;
  await player.seek(const Duration(seconds: 4));
  await app.tap(find.byKey(const Key('video-start-here')));
  await player.seek(const Duration(seconds: 16));
  await app.tap(find.byKey(const Key('video-end-here')));
  await player.seek(const Duration(seconds: 9));
  await app.tap(find.byKey(const Key('video-play')));
  await s.picture('player-part');
  await app.tap(find.byKey(const Key('video-menu')));
  await s.picture('player-menu');
  await s.closeSheet();
  await s.leave();
  await s.closeSheet();

  final navigator = s.tester.state<NavigatorState>(find.byType(Navigator).first);
  final now = (await s.tester.runAsync(() => app.core.workout(view.id)))!;
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => SummaryScreen(workoutId: view.id, initial: now),
      ),
    ),
  );
  await app.settle();
  await app.show(find.byKey(Key('video-${set.id}')));
  await s.picture('record');
});

/// Somebody under a bar, as a phone on the floor sees it.
class _Squat extends CustomPainter {
  const _Squat();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Paint fill(Color color) => Paint()..color = color;
    canvas
      ..drawRect(Offset.zero & size, fill(const Color(0xFF5B6168)))
      ..drawRect(Rect.fromLTWH(0, h * 0.72, w, h * 0.28), fill(const Color(0xFF34383D)));
    final body = Paint()
      ..color = const Color(0xFF17191C)
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(w * 0.52, h * 0.80)
      ..lineTo(w * 0.64, h * 0.64)
      ..lineTo(w * 0.36, h * 0.63)
      ..lineTo(w * 0.52, h * 0.44);
    canvas
      ..drawPath(path, body)
      ..drawCircle(Offset(w * 0.58, h * 0.36), w * 0.08, fill(const Color(0xFF17191C)))
      ..drawCircle(Offset(w * 0.50, h * 0.43), w * 0.24, fill(const Color(0xFFB0302B)))
      ..drawCircle(Offset(w * 0.50, h * 0.43), w * 0.05, fill(const Color(0xFFD8DADD)));
  }

  @override
  bool shouldRepaint(_Squat old) => false;
}
