/// The video of a set beside another one from the device: each is moved to the same moment,
/// then both play. The other one is only looked at, never kept.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/clips.dart';
import 'video_screen.dart';
import 'video_still.dart';
import 'video_strings.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key, required this.title, required this.clip, required this.other});

  final String title;
  final SetClip clip;
  final PickedClip other;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  List<ClipPlayer>? _players;

  /// Where each was when both began to play.
  List<Duration>? _began;
  bool _ready = false, _gone = false;
  double _speed = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_players == null) unawaited(_open());
  }

  Future<void> _open() async {
    final phone = context.appRead.phone;
    final players = _players = [phone.newPlayer(), phone.newPlayer()];
    try {
      final mine = await phone.clips.find(widget.clip.file);
      if (mine == null) throw StateError('no file');
      await players[0].open(mine);
      await players[1].open(phone.clips.place(widget.other));
      if (!mounted) return;
      // Two sounds at once help nobody.
      await players[1].mute();
      await players[0].seek(startOf(widget.clip));
      for (final player in players) {
        player.addListener(_tick);
      }
      if (mounted) setState(() => _ready = true);
    } on Object {
      if (mounted) setState(() => _gone = true);
    }
  }

  @override
  void dispose() {
    _players?.forEach((player) => player.dispose());
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  bool get _playing => _players!.any((player) => player.playing);

  Future<void> _all(Future<void> Function(ClipPlayer player) what) =>
      Future.wait(_players!.map(what));

  Future<void> _toggle() async {
    if (_playing) return _all((player) => player.pause());
    // Both at their end: from where they began.
    if (_players!.every((player) => player.position >= player.length - oneFrame)) await _again();
    _began ??= [for (final player in _players!) player.position];
    await _all((player) => player.play());
  }

  Future<void> _again() async {
    final began = _began;
    if (began == null) return;
    await _all((player) => player.pause());
    for (final (i, player) in _players!.indexed) {
      await player.seek(began[i]);
    }
  }

  Future<void> _step(Duration by) => _all((player) async {
    await player.pause();
    final to = player.position + by;
    await player.seek(
      to < Duration.zero
          ? Duration.zero
          : to > player.length
          ? player.length
          : to,
    );
  });

  @override
  Widget build(BuildContext context) {
    final w = VideoStrings(context.s);
    final side = Space.side(MediaQuery.sizeOf(context).width);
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
                  key: const Key('compare-back'),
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
                        title: w.cannotAdd,
                        body: w.cannotCompare,
                      ),
                    ),
                  )
                : !_ready
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: EdgeInsets.symmetric(horizontal: side),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, name) in [w.mine, w.other].indexed) ...[
                          if (i > 0) const SizedBox(width: Space.x5),
                          Expanded(child: _side(i, name)),
                        ],
                      ],
                    ),
                  ),
          ),
          if (_ready && !_gone) _controls(w),
        ],
      ),
    );
  }

  Widget _side(int i, String name) {
    final t = context.tokens;
    final player = _players![i];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.label.copyWith(color: t.fgDim),
              ),
              const SizedBox(height: Space.x2),
              Flexible(
                child: AspectRatio(
                  aspectRatio: player.aspect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.inner),
                    child: ColoredBox(color: t.bgDeep, child: player.view()),
                  ),
                ),
              ),
            ],
          ),
        ),
        VideoBar(
          key: Key('compare-bar-$i'),
          position: player.position,
          length: player.length,
          from: Duration.zero,
          to: player.length,
          label: '$name, ${VideoStrings(context.s).place}',
          onSeek: (to) {
            _began = null;
            unawaited(player.pause());
            unawaited(player.seek(to));
          },
        ),
      ],
    );
  }

  Widget _controls(VideoStrings w) {
    final t = context.tokens;
    return PageBottom(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            w.compareHint,
            textAlign: TextAlign.center,
            style: context.type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: Space.x3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GlassIconButton(
                key: const Key('compare-again'),
                icon: Icons.replay_rounded,
                tooltip: w.again,
                onPressed: _began == null ? null : _again,
              ),
              GlassIconButton(
                key: const Key('compare-frame-back'),
                icon: Icons.keyboard_arrow_left_rounded,
                tooltip: w.frameBack,
                onPressed: () => _step(-oneFrame),
              ),
              Pressable(
                key: const Key('compare-play'),
                onTap: _toggle,
                haptic: Haptic.light,
                semanticLabel: _playing ? w.pause : w.playBoth,
                excludeChildSemantics: true,
                borderRadius: BorderRadius.circular(32),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                  child: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 34,
                    color: t.accentInk,
                  ),
                ),
              ),
              GlassIconButton(
                key: const Key('compare-frame-on'),
                icon: Icons.keyboard_arrow_right_rounded,
                tooltip: w.frameOn,
                onPressed: () => _step(oneFrame),
              ),
              SpeedButton(
                key: const Key('compare-speed'),
                speed: _speed,
                onChanged: (speed) {
                  setState(() => _speed = speed);
                  unawaited(_all((player) => player.setSpeed(speed)));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
