/// Choosing a video, the words of a note, and the file with videos of sets.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/clips.dart';
import '../../platform/phone.dart';
import 'set_clips.dart';
import 'video_strings.dart';

/// Records or chooses a video. Asks for the camera only now, and says when it may not.
Future<PickedClip?> pickVideo(AppState app, {required bool camera}) async {
  final w = VideoStrings(app.s);
  try {
    return await app.phone.clips.pick(camera: camera);
  } on PhotoDenied {
    app.say(camera ? w.cameraDenied : w.videosDenied);
  } on Exception {
    app.say(w.cannotAdd);
  }
  return null;
}

/// The words at a moment of a video. Null when the sheet is closed.
Future<String?> askClipNote(BuildContext context, {required String title, required String text}) =>
    showFittinSheet<String>(
      context,
      title: title,
      builder: (_) => _NoteForm(text: text),
    );

/// Owns its text, so it lives as long as the sheet, closing animation included.
class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.text});

  final String text;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  late final _words = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = VideoStrings(context.s);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('video-words'),
            controller: _words,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            maxLength: 300,
            style: context.type.body,
            decoration: InputDecoration(hintText: w.noteHint),
          ),
          const SizedBox(height: Space.x2),
          PrimaryButton(
            key: const Key('video-words-save'),
            label: w.noteSave,
            onPressed: () => Navigator.of(context).pop(_words.text.trim()),
          ),
        ],
      ),
    );
  }
}

/// Gives a file away with [clip], or with all videos.
Future<void> backUpVideos(AppState app, {SetClip? clip, required Rect origin}) async {
  final w = VideoStrings(app.s);
  try {
    final count = await SetClips.of(app)
        .pack(clip: clip, name: 'fittin-videos.fittinclip', origin: origin);
    if (count == 0) app.say(w.packGone);
  } on Object {
    app.say(w.packFailed);
  }
}

/// Takes videos out of a file the lifter chooses, and says what became of them.
Future<void> bringVideosBack(AppState app, {ClipPlace? into}) async {
  final w = VideoStrings(app.s);
  try {
    final file = await app.phone.clips.pickPack();
    if (file == null) return;
    final found = await SetClips.of(app).unpack(file, into: into);
    app.say(
      found.isEmpty
          ? w.noPack
          : w.broughtBack(
              fresh: found.whereType<ClipFoundFresh>().length,
              there: found.whereType<ClipFoundThere>().length,
              noSet: found.whereType<ClipFoundNoSet>().length,
              damaged: found.whereType<ClipFoundUnreadable>().length,
            ),
    );
  } on Object {
    app.say(w.noPack);
  }
}

/// The row of the page about the lifter's data.
class VideosRow extends StatelessWidget {
  const VideosRow({super.key});

  @override
  Widget build(BuildContext context) {
    final w = VideoStrings(context.s);
    return SettingsRow(
      key: const Key('data-videos'),
      icon: Icons.videocam_outlined,
      label: w.videos,
      sub: w.videosSub,
      onTap: () async {
        final app = context.appRead;
        final heads = await app.attempt(app.core.clipHeads);
        if (heads == null || !context.mounted) return;
        await showFittinSheet<void>(
          context,
          title: w.videos,
          builder: (_) => _VideosSheet(heads: heads),
        );
      },
    );
  }
}

class _VideosSheet extends StatefulWidget {
  const _VideosSheet({required this.heads});

  final List<ClipHead> heads;

  @override
  State<_VideosSheet> createState() => _VideosSheetState();
}

class _VideosSheetState extends State<_VideosSheet> {
  /// A file is being written or read. That of many videos takes a while.
  bool _busy = false;

  Future<void> _run(Future<void> Function() what) async {
    setState(() => _busy = true);
    await what();
    if (mounted) Navigator.of(context).pop();
  }

  void _backUp() {
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    _run(() => backUpVideos(context.appRead, origin: origin));
  }

  @override
  Widget build(BuildContext context) {
    final w = VideoStrings(context.s);
    final heads = widget.heads;
    final app = context.appRead;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            heads.isEmpty
                ? w.videosNone
                : w.videosHere(heads.length, heads.fold(0, (sum, head) => sum + head.bytes)),
            style: context.type.body.copyWith(color: context.tokens.fgDim),
          ),
          const SizedBox(height: Space.x6),
          if (_busy)
            const SizedBox(
              height: 2 * Targets.min,
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (heads.isNotEmpty) ...[
              PrimaryButton(key: const Key('videos-back-up'), label: w.packAll, onPressed: _backUp),
              const SizedBox(height: Space.x3),
            ],
            SecondaryButton(
              key: const Key('videos-bring-back'),
              label: w.bringBack,
              onPressed: () => _run(() => bringVideosBack(app)),
            ),
          ],
        ],
      ),
    );
  }
}
