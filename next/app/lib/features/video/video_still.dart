/// The first picture of a set's video, small.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/clips.dart';

class VideoStill extends StatefulWidget {
  const VideoStill({super.key, required this.clip, this.size = const Size(56, 56)});

  final SetClip clip;
  final Size size;

  @override
  State<VideoStill> createState() => _VideoStillState();
}

class _VideoStillState extends State<VideoStill> {
  ClipPlayer? _player;
  bool _gone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_player == null) _open();
  }

  @override
  void didUpdateWidget(VideoStill old) {
    super.didUpdateWidget(old);
    if (old.clip.file != widget.clip.file) {
      _player?.dispose();
      _open();
    } else if (old.clip.from != widget.clip.from) {
      _player?.seek(startOf(widget.clip));
    }
  }

  Future<void> _open() async {
    final phone = context.appRead.phone;
    final player = _player = phone.newPlayer();
    _gone = false;
    try {
      final uri = await phone.clips.find(widget.clip.file);
      if (!mounted || player != _player) return;
      if (uri == null) return setState(() => _gone = true);
      await player.open(uri);
      if (!mounted || player != _player) return;
      await player.seek(startOf(widget.clip));
      if (mounted) setState(() {});
    } on Object {
      if (mounted && player == _player) setState(() => _gone = true);
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final player = _player!;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.inner),
        child: SizedBox.fromSize(
          size: widget.size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: t.inkFill),
              if (!_gone && player.length > Duration.zero)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(width: 100 * player.aspect, height: 100, child: player.view()),
                ),
              Center(
                child: _gone
                    ? Icon(Icons.videocam_off_outlined, size: 22, color: t.fgMuted)
                    : Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: t.bgDeep.withValues(alpha: 0.62),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.play_arrow_rounded, size: 18, color: t.fg),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the part to play begins and ends.
Duration startOf(SetClip clip) => _seconds(clip.from ?? 0);
Duration endOf(SetClip clip) => _seconds(clip.to ?? clip.seconds);

Duration _seconds(double seconds) => Duration(milliseconds: (seconds * 1000).round());
