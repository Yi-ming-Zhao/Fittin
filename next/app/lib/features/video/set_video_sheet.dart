/// The video of a set where the set is shown: a row to add or open it, and a small line in
/// the record of a workout.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/clips.dart';
import '../../platform/phone.dart';
import 'set_clips.dart';
import 'video_screen.dart';
import 'video_still.dart';
import 'video_strings.dart';

/// Records or chooses a video and keeps it for the set. Asks for the camera only now.
Future<void> _add(BuildContext context, String workout, String set) async {
  final app = context.appRead;
  final w = VideoStrings(app.s);
  final files = app.phone.clips;
  var camera = false;
  if (files.hasCamera) {
    final chosen = await showFittinSheet<bool>(
      context,
      title: w.addShort,
      builder: (sheet) => RowGroup(
        children: [
          SettingsRow(
            key: const Key('video-camera'),
            icon: Icons.videocam_outlined,
            label: w.camera,
            onTap: () => Navigator.of(sheet).pop(true),
          ),
          SettingsRow(
            key: const Key('video-gallery'),
            icon: Icons.video_library_outlined,
            label: w.gallery,
            onTap: () => Navigator.of(sheet).pop(false),
          ),
        ],
      ),
    );
    if (chosen == null) return;
    camera = chosen;
  }
  final PickedClip? picked;
  try {
    picked = await files.pick(camera: camera);
  } on PhotoDenied {
    return app.say(camera ? w.cameraDenied : w.videosDenied);
  } on Exception {
    return app.say(w.cannotAdd);
  }
  if (picked == null) return;
  if (!await SetClips.of(app).keep(workout, set, picked)) app.say(w.cannotAdd);
}

void _open(BuildContext context, String title, SetClip clip) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoScreen(title: title, clip: clip),
      ),
    );

String _length(SetClip clip) => clock((endOf(clip) - startOf(clip)).inSeconds);

/// The row "Video" of a set that is done.
class SetVideoRow extends StatefulWidget {
  const SetVideoRow({super.key, required this.workout, required this.set, required this.title});

  final String workout, set;

  /// Of the page that plays it: the exercise and the set.
  final String title;

  @override
  State<SetVideoRow> createState() => _SetVideoRowState();
}

class _SetVideoRowState extends State<SetVideoRow> {
  bool _busy = false;

  Future<void> _tap(SetClip? clip) async {
    if (clip != null) return _open(context, widget.title, clip);
    if (_busy) return;
    setState(() => _busy = true);
    await _add(context, widget.workout, widget.set);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final w = VideoStrings(app.s);
    final clips = SetClips.of(app);
    return ListenableBuilder(
      listenable: clips,
      builder: (context, _) {
        final clip = clips.find(widget.workout, widget.set);
        return SettingsRow(
          key: const Key('set-video'),
          icon: Icons.videocam_outlined,
          label: w.video,
          sub: clip == null ? w.add : _length(clip),
          trailing: clip != null
              ? VideoStill(clip: clip, size: const Size(44, 44))
              : _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: () => _tap(clip),
        );
      },
    );
  }
}

/// The still of a set's video in the record of a workout; nothing without one.
class SetVideoLine extends StatelessWidget {
  const SetVideoLine({super.key, required this.workout, required this.set, required this.title});

  final String workout, set, title;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final w = VideoStrings(app.s);
    final clips = SetClips.of(app);
    return ListenableBuilder(
      listenable: clips,
      builder: (context, _) {
        final clip = clips.find(workout, set);
        if (clip == null) return const SizedBox.shrink();
        final type = context.type;
        return Align(
          alignment: Alignment.centerLeft,
          child: Pressable(
            key: Key('video-$set'),
            onTap: () => _open(context, title, clip),
            borderRadius: BorderRadius.circular(Radii.inner),
            semanticLabel: '${w.video}, ${_length(clip)}',
            excludeChildSemantics: true,
            child: Padding(
              padding: const EdgeInsets.only(top: Space.x1, bottom: Space.x2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VideoStill(clip: clip, size: const Size(64, 48)),
                  const SizedBox(width: Space.x3),
                  Text(
                    _length(clip),
                    style: type.label.copyWith(
                      color: context.tokens.fgDim,
                      fontFeatures: type.numInline.fontFeatures,
                    ),
                  ),
                  const SizedBox(width: Space.x3),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
