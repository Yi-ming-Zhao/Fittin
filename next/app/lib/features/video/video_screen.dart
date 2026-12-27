/// The player: play, one picture on or back, slow, and which part to play. The file is
/// never changed; "start here" and "end here" are only marks.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/clips.dart';
import '../../widgets/set_sheets.dart';
import 'set_clips.dart';
import 'video_still.dart';
import 'video_strings.dart';

/// A thirtieth of a second: phones record at 30 or 60.
const _frame = Duration(milliseconds: 34);

class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key, required this.title, required this.clip});

  final String title;
  final SetClip clip;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late SetClip _clip = widget.clip;
  ClipPlayer? _player;
  bool _ready = false, _gone = false;
  double _speed = 1;

  Duration get _from => startOf(_clip);
  Duration get _to => endOf(_clip);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_player == null) unawaited(_open());
  }

  Future<void> _open() async {
    final phone = context.appRead.phone;
    final player = _player = phone.newPlayer();
    try {
      final uri = await phone.clips.find(_clip.file);
      if (uri == null) throw StateError('no file');
      await player.open(uri);
      if (!mounted) return;
      await player.seek(_from);
      player.addListener(_tick);
      if (mounted) setState(() => _ready = true);
    } on Object {
      if (mounted) setState(() => _gone = true);
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  /// Stops at the end of the part.
  void _tick() {
    final player = _player!;
    if (player.playing && player.position >= _to) unawaited(player.pause());
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    final player = _player!;
    if (player.playing) return player.pause();
    if (player.position >= _to - _frame || player.position < _from) await player.seek(_from);
    await player.play();
  }

  Future<void> _step(Duration by) async {
    final player = _player!;
    await player.pause();
    final to = player.position + by;
    await player.seek(
      to < Duration.zero
          ? Duration.zero
          : to > player.length
          ? player.length
          : to,
    );
  }

  Future<void> _mark({bool start = false, bool end = false}) async {
    final here = _player!.position.inMilliseconds / 1000, last = _clip.seconds;
    var (double? from, double? to) = (null, null);
    if (start) {
      from = here;
      to = (_clip.to ?? last) > here ? _clip.to ?? last : last;
    } else if (end) {
      to = here < last ? here : last;
      from = (_clip.from ?? 0) < to ? _clip.from ?? 0 : 0;
    }
    // A part of no length is no part.
    if (from != null && to != null && to - from < 0.1) return;
    final marked = await SetClips.of(context.appRead).mark(_clip, from, to);
    if (marked != null && mounted) setState(() => _clip = marked);
  }

  Future<void> _share() async {
    final app = context.appRead;
    final w = VideoStrings(app.s);
    unawaited(_player?.pause());
    final sure = await showFittinDialog<bool>(
      context,
      title: w.shareTitle,
      body: w.shareBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(w.shareYes, true, primary: true),
      ],
    );
    if (sure != true || !mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    await app.phone.clips.give(
      _clip.file,
      name: 'fittin-set.${_clip.file.split('.').last}',
      origin: box.localToGlobal(Offset.zero) & const Size(1, 1),
    );
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final w = VideoStrings(app.s);
    unawaited(_player?.pause());
    final sure = await showFittinDialog<bool>(
      context,
      title: w.deleteTitle,
      body: w.deleteBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(w.deleteYes, true, destructive: true),
      ],
    );
    if (sure != true || !mounted) return;
    if (await SetClips.of(app).delete(_clip) && mounted) Navigator.of(context).pop();
  }

  void _menu() {
    final w = VideoStrings(context.appRead.s);
    showMenuSheet(
      context,
      title: w.video,
      lines: [
        if (!_gone) menuLine(Icons.ios_share_rounded, w.share, _share),
        menuLine(Icons.delete_outline_rounded, w.delete, _delete, danger: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = VideoStrings(context.s);
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final player = _player;
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3),
            child: Row(
              children: [
                GlassIconButton(
                  key: const Key('video-back'),
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: context.s.t('back'),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                GlassIconButton(
                  key: const Key('video-menu'),
                  icon: Icons.more_horiz_rounded,
                  tooltip: w.options,
                  onPressed: _menu,
                ),
              ],
            ),
          ),
          Expanded(
            child: _gone
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: side),
                      child: ErrorState(
                        icon: Icons.videocam_off_outlined,
                        title: w.gone,
                        body: w.goneBody,
                      ),
                    ),
                  )
                : !_ready
                ? const Center(child: CircularProgressIndicator())
                : Pressable(
                    key: const Key('video-picture'),
                    onTap: _toggle,
                    overlay: false,
                    pressedScale: 1,
                    semanticLabel: player!.playing ? w.pause : w.play,
                    excludeChildSemantics: true,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: player.aspect,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(Radii.inner),
                          child: ColoredBox(color: t.bgDeep, child: player.view()),
                        ),
                      ),
                    ),
                  ),
          ),
          if (_ready && !_gone) _controls(context, w, player!),
        ],
      ),
    );
  }

  Widget _controls(BuildContext context, VideoStrings w, ClipPlayer player) {
    final t = context.tokens;
    final marked = _clip.from != null;
    return PageBottom(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VideoBar(
            position: player.position,
            length: player.length,
            from: _from,
            to: _to,
            label: w.place,
            onSeek: (to) {
              unawaited(player.pause());
              unawaited(player.seek(to));
            },
          ),
          const SizedBox(height: Space.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GlassIconButton(
                key: const Key('video-frame-back'),
                icon: Icons.keyboard_arrow_left_rounded,
                tooltip: w.frameBack,
                onPressed: () => _step(-_frame),
              ),
              Pressable(
                key: const Key('video-play'),
                onTap: _toggle,
                haptic: Haptic.light,
                semanticLabel: player.playing ? w.pause : w.play,
                excludeChildSemantics: true,
                borderRadius: BorderRadius.circular(32),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                  child: Icon(
                    player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 34,
                    color: t.accentInk,
                  ),
                ),
              ),
              GlassIconButton(
                key: const Key('video-frame-on'),
                icon: Icons.keyboard_arrow_right_rounded,
                tooltip: w.frameOn,
                onPressed: () => _step(_frame),
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          FittinSegmented<double>(
            key: const Key('video-speed'),
            value: _speed,
            options: const [(1, '1×'), (0.5, '½×'), (0.25, '¼×')],
            onChanged: (speed) {
              setState(() => _speed = speed);
              unawaited(player.setSpeed(speed));
            },
          ),
          const SizedBox(height: Space.x1),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.x2,
            children: [
              TextAction(
                key: const Key('video-start-here'),
                label: w.startHere,
                onPressed: () => _mark(start: true),
              ),
              TextAction(
                key: const Key('video-end-here'),
                label: w.endHere,
                onPressed: () => _mark(end: true),
              ),
              if (marked)
                TextAction(key: const Key('video-whole'), label: w.whole, onPressed: _mark),
            ],
          ),
        ],
      ),
    );
  }
}

/// "0:07.4".
String placeText(Duration at) =>
    '${at.inMinutes}:${(at.inSeconds % 60).toString().padLeft(2, '0')}'
    '.${at.inMilliseconds % 1000 ~/ 100}';

/// Where the video is; the part to play in full colour, the rest of it faint.
class VideoBar extends StatelessWidget {
  const VideoBar({
    super.key,
    required this.position,
    required this.length,
    required this.from,
    required this.to,
    required this.label,
    required this.onSeek,
  });

  final Duration position, length, from, to;
  final String label;
  final ValueChanged<Duration> onSeek;

  double _share(Duration at) =>
      length == Duration.zero ? 0 : (at.inMilliseconds / length.inMilliseconds).clamp(0, 1);

  Duration _at(double share) => length * share.clamp(0, 1).toDouble();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final time = type.label.copyWith(color: t.fgDim, fontFeatures: type.numInline.fontFeatures);
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, room) {
            final width = room.maxWidth;
            void seek(Offset at) => onSeek(_at(at.dx / width));
            return Semantics(
              slider: true,
              label: label,
              value: placeText(position),
              increasedValue: placeText(_at(_share(position) + 0.1)),
              decreasedValue: placeText(_at(_share(position) - 0.1)),
              onIncrease: () => onSeek(_at(_share(position) + 0.1)),
              onDecrease: () => onSeek(_at(_share(position) - 0.1)),
              child: GestureDetector(
                key: const Key('video-bar'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (tap) => seek(tap.localPosition),
                onHorizontalDragStart: (drag) => seek(drag.localPosition),
                onHorizontalDragUpdate: (drag) => seek(drag.localPosition),
                child: CustomPaint(
                  size: Size(width, Targets.min),
                  painter: _BarPainter(
                    at: _share(position),
                    from: _share(from),
                    to: _share(to),
                    rest: t.inkFill,
                    part: t.accentDim,
                    done: t.accent,
                    knob: t.fg,
                  ),
                ),
              ),
            );
          },
        ),
        ExcludeSemantics(
          child: Row(
            children: [
              Text(placeText(position), style: time),
              const Spacer(),
              Text(placeText(length), style: time.copyWith(color: t.fgMuted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter({
    required this.at,
    required this.from,
    required this.to,
    required this.rest,
    required this.part,
    required this.done,
    required this.knob,
  });

  final double at, from, to;
  final Color rest, part, done, knob;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    void line(double a, double b, Color color, double thick) {
      if (b <= a) return;
      canvas.drawRRect(
        RRect.fromLTRBR(
          a * size.width,
          middle - thick / 2,
          b * size.width,
          middle + thick / 2,
          Radius.circular(thick / 2),
        ),
        Paint()..color = color,
      );
    }

    line(0, 1, rest, 4);
    line(from, to, part, 8);
    line(from, at.clamp(from, to), done, 8);
    if (from > 0 || to < 1) {
      for (final mark in [from, to]) {
        final x = (mark * size.width).clamp(1.5, size.width - 1.5);
        canvas.drawLine(
          Offset(x, middle - 12),
          Offset(x, middle + 12),
          Paint()
            ..color = done
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    canvas.drawCircle(
      Offset((at * size.width).clamp(8, size.width - 8), middle),
      8,
      Paint()..color = knob,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      (old.at, old.from, old.to, old.rest, old.part, old.done, old.knob) !=
      (at, from, to, rest, part, done, knob);
}
