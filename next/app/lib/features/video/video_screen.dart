/// The player: play, one picture on or back, slow, which part to play, and what was written
/// or drawn at a moment. The file is never changed; all of that is kept beside it.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/clips.dart';
import '../../widgets/set_sheets.dart';
import 'compare_screen.dart';
import 'drawing.dart';
import 'set_clips.dart';
import 'video_sheet.dart';
import 'video_still.dart';
import 'video_strings.dart';

/// A thirtieth of a second: phones record at 30 or 60.
const oneFrame = Duration(milliseconds: 34);

/// What the buttons at the bottom are for.
enum _Tool { play, part, draw }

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
  _Tool _tool = _Tool.play;

  /// The note that is shown, by its place in the list.
  int? _note;

  /// What is being drawn, and which of its points a finger holds.
  List<ClipPoint> _points = const [];
  double? _angle;
  int _held = 0;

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
    setState(() => _note = null);
    if (player.playing) return player.pause();
    if (player.position >= _to - oneFrame || player.position < _from) await player.seek(_from);
    await player.play();
  }

  Future<void> _step(Duration by) async {
    final player = _player!;
    setState(() => _note = null);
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

  /// Where the video stands, in seconds.
  double get _here => _player!.position.inMilliseconds / 1000;

  Future<void> _mark({bool start = false, bool end = false}) async {
    final here = _here, last = _clip.seconds;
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
    await _save(from: from, to: to, notes: _clip.notes);
  }

  Future<void> _save({double? from, double? to, required List<ClipNote> notes}) async {
    final clip = SetClip(
      id: _clip.id,
      workout: _clip.workout,
      set: _clip.set,
      at: _clip.at,
      file: _clip.file,
      bytes: _clip.bytes,
      seconds: _clip.seconds,
      aspect: _clip.aspect,
      from: from,
      to: to,
      notes: notes,
    );
    final saved = await SetClips.of(context.appRead).change(clip);
    if (saved != null && mounted) setState(() => _clip = saved);
  }

  /// Changes the note that is shown, or adds one here.
  Future<void> _saveNote({String? text, List<ClipPoint>? points}) async {
    final old = _note == null ? null : _clip.notes[_note!];
    final note = ClipNote(
      at: old?.at ?? _here,
      text: text ?? old?.text ?? '',
      points: points ?? old?.points ?? const [],
    );
    final notes = [
      for (final one in _clip.notes)
        if (one != old) one,
      if (note.text.isNotEmpty || note.points.isNotEmpty) note,
    ];
    await _save(from: _clip.from, to: _clip.to, notes: notes);
    if (!mounted) return;
    final at = _clip.notes.indexWhere(
      (one) =>
          one.at == note.at && one.text == note.text && one.points.length == note.points.length,
    );
    setState(() => _note = at < 0 ? null : at);
  }

  Future<void> _write() async {
    final w = VideoStrings(context.appRead.s);
    await _player!.pause();
    if (!mounted) return;
    final text = await askClipNote(
      context,
      title: w.noteAt(placeText(_player!.position)),
      text: _note == null ? '' : _clip.notes[_note!].text,
    );
    if (text != null && mounted) await _saveNote(text: text);
  }

  Future<void> _draw() async {
    await _player!.pause();
    if (!mounted) return;
    setState(() {
      _tool = _Tool.draw;
      _points = _note == null ? const [] : _clip.notes[_note!].points;
      _angle = _note == null ? null : _clip.notes[_note!].angle;
    });
  }

  /// A finger comes down: on a point, which it then moves, or on the picture, where the
  /// next point is put.
  void _down(Offset at, Size size) {
    var nearest = 32.0;
    var held = -1;
    for (final (i, point) in _points.indexed) {
      final far = (Offset(point.x * size.width, point.y * size.height) - at).distance;
      if (far < nearest) (nearest, held) = (far, i);
    }
    if (held < 0) {
      if (_points.length == 3) return setState(() => _held = -1);
      held = _points.length;
    }
    _held = held;
    _put(at, size);
  }

  void _put(Offset at, Size size) {
    if (_held < 0) return;
    final point = ClipPoint(
      x: (at.dx / size.width).clamp(0, 1).toDouble(),
      y: (at.dy / size.height).clamp(0, 1).toDouble(),
    );
    _show([..._points.take(_held), point, ..._points.skip(_held + 1)]);
  }

  Future<void> _show(List<ClipPoint> points) async {
    setState(() {
      _points = points;
      if (points.length < 3) _angle = null;
    });
    if (points.length < 3) return;
    final angle = await context.appRead.core.clipAngle(_clip.aspect, points);
    // Another one may have been drawn since.
    if (mounted && _points == points) setState(() => _angle = angle);
  }

  Future<void> _keepDrawing() async {
    await _saveNote(points: _points);
    if (mounted) setState(() => _tool = _Tool.play);
  }

  /// Goes to a note. The one that is shown already can be changed.
  Future<void> _toNote(int which) async {
    final note = _clip.notes[which], player = _player!;
    if (_note != which) {
      setState(() => _note = which);
      await player.pause();
      return player.seek(Duration(milliseconds: (note.at * 1000).round()));
    }
    final w = VideoStrings(context.appRead.s);
    await showMenuSheet(
      context,
      title: w.noteAt(placeText(player.position)),
      lines: [
        menuLine(Icons.notes_rounded, note.text.isEmpty ? w.write : w.changeText, _write),
        menuLine(Icons.polyline_outlined, note.points.isEmpty ? w.draw : w.changeDrawing, _draw),
        menuLine(
          Icons.delete_outline_rounded,
          w.deleteNote,
          () => _saveNote(text: '', points: const []),
          danger: true,
        ),
      ],
    );
  }

  Future<void> _compare() async {
    final app = context.appRead;
    await _player!.pause();
    final other = await pickVideo(app, camera: false);
    if (other == null) return;
    if (!mounted) return app.phone.clips.drop(other);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompareScreen(title: widget.title, clip: _clip, other: other),
      ),
    );
    await app.phone.clips.drop(other).catchError((Object _) {});
  }

  /// The video alone, or a file that brings it and its notes back.
  Future<void> _share({bool withNotes = false}) async {
    final app = context.appRead;
    final w = VideoStrings(app.s);
    unawaited(_player?.pause());
    final sure = await showFittinDialog<bool>(
      context,
      title: withNotes ? w.packTitle : w.shareTitle,
      body: withNotes ? w.packBody : w.shareBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(withNotes ? w.packYes : w.shareYes, true, primary: true),
      ],
    );
    if (sure != true || !mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & const Size(1, 1);
    if (withNotes) return backUpVideos(app, clip: _clip, origin: origin);
    await app.phone.clips.give(
      _clip.file,
      name: 'fittin-set.${_clip.file.split('.').last}',
      origin: origin,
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
        if (!_gone) ...[
          menuLine(Icons.ios_share_rounded, w.share, _share),
          menuLine(
            Icons.inventory_2_outlined,
            w.pack,
            () => _share(withNotes: true),
            sub: w.packSub,
          ),
        ],
        menuLine(Icons.delete_outline_rounded, w.delete, _delete, danger: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = VideoStrings(context.s);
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
                : Center(
                    child: AspectRatio(aspectRatio: player!.aspect, child: _picture(w, player)),
                  ),
          ),
          if (_ready && !_gone) _controls(context, w, player!),
        ],
      ),
    );
  }

  Widget _picture(VideoStrings w, ClipPlayer player) {
    final t = context.tokens;
    final drawing = _tool == _Tool.draw;
    final note = _note == null ? null : _clip.notes[_note!];
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(Radii.inner),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: t.bgDeep, child: player.view()),
          if (drawing)
            ClipDrawing(points: _points, angle: _angle, handles: true)
          else if (note != null)
            ClipDrawing(points: note.points, angle: note.angle),
          if (!drawing && note != null && note.text.isNotEmpty)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                color: t.bgDeep.withValues(alpha: 0.82),
                padding: const EdgeInsets.all(Space.x3),
                child: Text(
                  note.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.label.copyWith(color: t.fg),
                ),
              ),
            ),
        ],
      ),
    );
    if (drawing) {
      return LayoutBuilder(
        builder: (context, room) => Semantics(
          label: w.drawHint,
          child: GestureDetector(
            key: const Key('video-draw-on'),
            behavior: HitTestBehavior.opaque,
            onPanDown: (at) => _down(at.localPosition, room.biggest),
            onPanUpdate: (at) => _put(at.localPosition, room.biggest),
            child: picture,
          ),
        ),
      );
    }
    return Pressable(
      key: const Key('video-picture'),
      onTap: _toggle,
      overlay: false,
      pressedScale: 1,
      semanticLabel: player.playing ? w.pause : w.play,
      excludeChildSemantics: true,
      child: picture,
    );
  }

  /// One line of small buttons.
  Widget _tools(List<(String, String, VoidCallback?)> tools) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Space.x1,
    children: [
      for (final (key, label, tap) in tools)
        TextAction(key: Key('video-$key'), label: label, onPressed: tap),
    ],
  );

  Widget _drawControls(VideoStrings w) => PageBottom(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _points.length < 2 ? w.drawHint : w.moveHint,
          textAlign: TextAlign.center,
          style: context.type.label.copyWith(color: context.tokens.fgDim),
        ),
        const SizedBox(height: Space.x1),
        _tools([
          (
            'undo',
            w.undoPoint,
            _points.isEmpty ? null : () => _show(_points.sublist(0, _points.length - 1)),
          ),
          ('draw-cancel', context.s.t('cancel'), () => setState(() => _tool = _Tool.play)),
        ]),
        const SizedBox(height: Space.x1),
        PrimaryButton(
          key: const Key('video-draw-save'),
          label: w.keepDrawing,
          onPressed: _points.length < 2 ? null : _keepDrawing,
        ),
      ],
    ),
  );

  Widget _controls(BuildContext context, VideoStrings w, ClipPlayer player) {
    if (_tool == _Tool.draw) return _drawControls(w);
    final t = context.tokens;
    final marked = _clip.from != null;
    return PageBottom(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_clip.notes.isNotEmpty) ...[
            _Notes(notes: _clip.notes, shown: _note, onTap: _toNote),
            const SizedBox(height: Space.x1),
          ],
          VideoBar(
            notes: [
              for (final note in _clip.notes) Duration(milliseconds: (note.at * 1000).round()),
            ],
            position: player.position,
            length: player.length,
            from: _from,
            to: _to,
            label: w.place,
            onSeek: (to) {
              setState(() => _note = null);
              unawaited(player.pause());
              unawaited(player.seek(to));
            },
          ),
          const SizedBox(height: Space.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SpeedButton(
                key: const Key('video-speed'),
                speed: _speed,
                onChanged: (speed) {
                  setState(() => _speed = speed);
                  unawaited(player.setSpeed(speed));
                },
              ),
              GlassIconButton(
                key: const Key('video-frame-back'),
                icon: Icons.keyboard_arrow_left_rounded,
                tooltip: w.frameBack,
                onPressed: () => _step(-oneFrame),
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
                onPressed: () => _step(oneFrame),
              ),
              GlassIconButton(
                key: const Key('video-part'),
                icon: Icons.content_cut_rounded,
                tooltip: w.part,
                active: _tool == _Tool.part,
                onPressed: () =>
                    setState(() => _tool = _tool == _Tool.part ? _Tool.play : _Tool.part),
              ),
            ],
          ),
          const SizedBox(height: Space.x1),
          _tools(
            _tool == _Tool.part
                ? [
                    ('start-here', w.startHere, () => _mark(start: true)),
                    ('end-here', w.endHere, () => _mark(end: true)),
                    if (marked) ('whole', w.whole, _mark),
                  ]
                : [
                    ('write', w.note, _write),
                    ('draw', w.draw, _draw),
                    ('compare', w.compare, _compare),
                  ],
          ),
        ],
      ),
    );
  }
}

/// How fast: a tap goes on to the next speed.
class SpeedButton extends StatelessWidget {
  const SpeedButton({super.key, required this.speed, required this.onChanged});

  final double speed;
  final ValueChanged<double> onChanged;

  static const _speeds = [(1.0, '1×'), (0.5, '½×'), (0.25, '¼×')];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final now = _speeds.indexWhere((one) => one.$1 == speed);
    return Pressable(
      onTap: () => onChanged(_speeds[(now + 1) % _speeds.length].$1),
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.pill),
      semanticLabel: '${VideoStrings(context.s).speed}, ${_speeds[now].$2}',
      excludeChildSemantics: true,
      child: SizedBox.square(
        dimension: Targets.min,
        child: Center(
          child: Text(
            _speeds[now].$2,
            maxLines: 1,
            style: context.type.body.copyWith(
              fontWeight: FontWeight.w600,
              color: speed == 1 ? t.fg : t.accent,
            ),
          ),
        ),
      ),
    );
  }
}

/// What was written and drawn, in one line that scrolls.
class _Notes extends StatelessWidget {
  const _Notes({required this.notes, required this.shown, required this.onTap});

  final List<ClipNote> notes;
  final int? shown;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (i, note) in notes.indexed) ...[
          if (i > 0) const SizedBox(width: Space.x2),
          FittinChip(
            key: Key('video-note-$i'),
            icon: note.points.isEmpty ? Icons.notes_rounded : Icons.polyline_outlined,
            label: placeText(Duration(milliseconds: (note.at * 1000).round())),
            number: true,
            selected: i == shown,
            onTap: () => onTap(i),
          ),
        ],
      ],
    ),
  );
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
    this.notes = const [],
  });

  final Duration position, length, from, to;

  /// Moments with a note: a dot over the bar.
  final List<Duration> notes;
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
                    notes: [for (final note in notes) _share(note)],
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
    required this.notes,
    required this.rest,
    required this.part,
    required this.done,
    required this.knob,
  });

  final double at, from, to;
  final List<double> notes;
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
    for (final note in notes) {
      canvas.drawCircle(
        Offset((note * size.width).clamp(3, size.width - 3), middle - 16),
        3,
        Paint()..color = knob,
      );
    }
    canvas.drawCircle(
      Offset((at * size.width).clamp(8, size.width - 8), middle),
      8,
      Paint()..color = knob,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      !listEquals(old.notes, notes) ||
      (old.at, old.from, old.to, old.rest, old.part, old.done, old.knob) !=
          (at, from, to, rest, part, done, knob);
}
