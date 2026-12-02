import 'clip_drawing.dart';
import 'set_camera_capture.dart';
import 'dart:convert';
import '../../domain/strength_archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../../application/auth_provider.dart';
import '../../data/set_clip.dart';
import '../../data/private_file_export.dart';
import '../../domain/set_clip_backup.dart';

class SetClipButton extends ConsumerWidget {
  const SetClipButton({
    super.key,
    required this.logId,
    required this.slot,
    required this.setId,
    required this.zh,
  });
  final String logId, slot, setId;
  final bool zh;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kIsWeb &&
        !{
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }.contains(defaultTargetPlatform)) {
      return const SizedBox.shrink();
    }
    final owner = ref.watch(currentUserIdProvider);
    final id = localSetClipId(owner, logId, slot, setId);
    return IconButton(
      tooltip: zh ? '本组私有视频' : 'Private set video',
      icon: const Icon(Icons.video_library_outlined),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _ClipSheet(id: id, owner: owner, zh: zh),
      ),
    );
  }
}

class _ClipSheet extends ConsumerStatefulWidget {
  const _ClipSheet({required this.id, required this.owner, required this.zh});
  final String id;
  final String? owner;
  final bool zh;
  @override
  ConsumerState<_ClipSheet> createState() => _ClipState();
}

class _ClipState extends ConsumerState<_ClipSheet> {
  VideoPlayerController? player, reference;
  void Function()? dropReference;
  Future<void> closeReference() async {
    final p = reference, drop = dropReference;
    reference = null;
    dropReference = null;
    try {
      await p?.dispose();
    } finally {
      drop?.call();
    }
  }

  Future<void> compare() async {
    if (busy || !live) return;
    setState(() => busy = true);
    try {
      final file = await selectLocalSetVideo();
      if (file == null || !live) return;
      if (await file.length() > 256 * 1024 * 1024) {
        throw const FormatException();
      }
      final clip = await compareSetClip(file);
      try {
        await clip.player.initialize().timeout(const Duration(seconds: 18));
        await clip.player.setVolume(0);
        if (!live) return;
        await closeReference();
        if (!live) return;
        reference = clip.player;
        dropReference = clip.release;
      } finally {
        if (!identical(reference, clip.player)) {
          await clip.player.dispose().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          );
          clip.release();
        }
      }
    } catch (_) {
      if (live) error = widget.zh ? '对照片段不可读' : 'Could not open reference clip';
    } finally {
      if (live) setState(() => busy = false);
    }
  }

  void Function()? release;
  bool drawing = false;
  int anchor = 0;
  List<Offset> points = [];
  List<String> marks = [];
  Future<void> saveMark() async {
    if (!live || points.length < 2) return;
    final next = [
      ...marks,
      jsonEncode({
        'ms': anchor,
        'xy': [
          for (final p in points) [p.dx, p.dy],
        ],
      }),
    ];
    if (!live) return;
    await writeClipNotes(widget.id, 'marks', next);
    if (live) {
      setState(() {
        marks = next;
        drawing = false;
        points = [];
      });
    }
  }

  bool busy = true, stored = false;
  Future<void> transfer(bool restore) async {
    if (busy || !live) return;
    setState(() {
      busy = true;
      error = null;
    });
    final zh = widget.zh;
    try {
      SetClipBackup? backup;
      if (restore) {
        final file = await selectSetBackup();
        if (file == null || !live) return;
        if (await file.length() > SetClipBackup.maxSize) {
          throw const FormatException();
        }
        backup = SetClipBackup.decode(await file.readAsBytes());
      }
      if (!mounted || !live) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            restore
                ? (zh ? '恢复到当前组？' : 'Restore to this set?')
                : (zh ? '导出本组原片？' : 'Export this set video?'),
          ),
          content: Text(
            restore
                ? (zh
                      ? '包含 ${backup!.notes.length} 条文字和 ${backup.marks.length} 个画面标注。只绑定到你选的这组，不覆盖已有视频。'
                      : 'Contains ${backup!.notes.length} notes and ${backup.marks.length} frame marks. Bound to this set only; an existing video is never replaced.')
                : (zh
                      ? '文件包含未经遮挡的原视频及标注。仅保存或发送给你选择的位置；得到文件的人可以查看。'
                      : 'Includes the original unredacted video and notes. Anyone with the file can view them.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(zh ? '取消' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                restore ? (zh ? '恢复' : 'Restore') : (zh ? '导出' : 'Export'),
              ),
            ),
          ],
        ),
      );
      if (ok != true || !live) return;
      if (restore) {
        final item = backup!;
        await saveSetClip(
          widget.id,
          XFile.fromData(item.video, mimeType: item.mime),
          notes: item.notes,
          marks: item.marks,
        );
        if (live) await load();
      } else {
        backup = await backupSetClip(widget.id);
        if (backup == null) throw StateError('Missing clip');
        if (!mounted || !live) return;
        final box = context.findRenderObject() as RenderBox;
        await exportPrivateFile(
          backup.encode(),
          'fittin-set-${widget.id.substring(0, 12)}.fittinclip',
          box.localToGlobal(Offset.zero) & box.size,
          mime: 'application/octet-stream',
          extension: 'fittinclip',
        );
      }
    } catch (_) {
      if (live) {
        stored = await hasSetClip(widget.id);
        error = zh
            ? '未完成。请检查备份完整性、可用空间，以及本组是否已有视频。'
            : 'Could not finish. Check file integrity, storage and whether this set already has a clip.';
      }
    } finally {
      if (live) setState(() => busy = false);
    }
  }

  String? error;
  double? fps;
  List<String> notes = [];
  bool get live => mounted && ref.read(currentUserIdProvider) == widget.owner;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> closePlayer() async {
    await closeReference();
    final old = player;
    final cleanup = release;
    player = null;
    release = null;
    await old?.dispose();
    cleanup?.call();
  }

  Future<void> load() async {
    try {
      stored = await hasSetClip(widget.id);
      final clip = stored ? await openSetClip(widget.id) : null;
      if (clip != null) {
        try {
          await clip.player.initialize().timeout(const Duration(seconds: 18));
        } catch (_) {
          await clip.player.dispose().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          );
          clip.release();
          rethrow;
        }
        if (!live) {
          await clip.player.dispose().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          );
          clip.release();
          return;
        }
        player = clip.player;
        release = clip.release;
        fps = await clipFrameRate(widget.id);
      }
      marks = await clipNotes(widget.id, 'marks');
      notes = await clipNotes(widget.id, 'notes');
    } catch (_) {
      error = widget.zh ? '此片段暂不能播放' : 'This clip cannot be played';
    } finally {
      if (live) setState(() => busy = false);
    }
  }

  Future<void> pick(bool camera) async {
    if (busy) return;
    final navigator = Navigator.of(context);
    XFile? captured;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final XFile? source = camera
          ? captured = await navigator.push<XFile>(
              MaterialPageRoute(
                builder: (_) =>
                    SetCameraCapture(owner: widget.owner, zh: widget.zh),
              ),
            )
          : await selectLocalSetVideo();
      if (source == null || !live) return;
      if (await source.length() > 256 * 1024 * 1024) {
        throw const FormatException();
      }
      if (!live) return;
      await saveSetClip(widget.id, source);
      await closePlayer();
      await load();
    } catch (_) {
      if (live) {
        error = widget.zh
            ? '无法保存，请检查权限、格式（最大 256 MB）和剩余空间。'
            : 'Could not save. Check permissions, format (256 MB max) and free space.';
      }
    } finally {
      if (captured != null) await discardCameraScratch(captured);
      if (live) setState(() => busy = false);
    }
  }

  Future<void> annotate() async {
    final ms = player?.value.position.inMilliseconds ?? 0;
    var draft = '';
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(widget.zh ? '此刻的备注' : 'Note at this time'),
          content: TextField(
            autofocus: true,
            maxLength: 300,
            onChanged: (v) => update(() => draft = v),
          ),
          actions: [
            TextButton(
              onPressed: draft.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, draft.trim()),
              child: Text(widget.zh ? '保存' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (text == null || text.isEmpty || !live) return;
    final next = [...notes, '$ms\t$text'];
    await writeClipNotes(widget.id, 'notes', next);
    if (live) setState(() => notes = next);
  }

  @override
  void dispose() {
    closePlayer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zh = widget.zh;
    final p = player;
    if (ref.watch(currentUserIdProvider) != widget.owner) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              zh ? '本组视频 · 仅本机' : 'Set video · on this device',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (error != null) Text(error!),
            if (busy) const LinearProgressIndicator(),
            if (p != null && !busy) ...[
              if (reference == null)
                AspectRatio(
                  aspectRatio: p.value.aspectRatio,
                  child: LayoutBuilder(
                    builder: (ctx, c) => GestureDetector(
                      onTapDown: !drawing
                          ? null
                          : (e) {
                              final pt = Offset(
                                (e.localPosition.dx / c.maxWidth).clamp(0, 1),
                                (e.localPosition.dy / c.maxHeight).clamp(0, 1),
                              );
                              setState(
                                () => points = points.length >= 3
                                    ? [pt]
                                    : [...points, pt],
                              );
                            },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VideoPlayer(p),
                          IgnorePointer(
                            child: CustomPaint(
                              painter: ClipDrawing(
                                points,
                                Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              VideoProgressIndicator(p, allowScrubbing: true),
              if (fps case final rate?)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${rate.toStringAsFixed(rate % 1 == 0 ? 0 : 2)} fps · ${zh ? "文件标称" : "nominal"}',
                    ),
                    for (final direction in [-1, 1])
                      IconButton(
                        tooltip: direction < 0
                            ? (zh ? '向前一个标称帧间隔' : 'Back one nominal frame')
                            : (zh ? '向后一个标称帧间隔' : 'Advance one nominal frame'),
                        icon: Icon(
                          direction < 0 ? Icons.skip_previous : Icons.skip_next,
                        ),
                        onPressed: () async {
                          await p.pause();
                          final at =
                              (p.value.position.inMicroseconds +
                                      direction * (1000000 / rate).round())
                                  .clamp(0, p.value.duration.inMicroseconds);
                          await p.seekTo(Duration(microseconds: at));
                          if (live) setState(() {});
                        },
                      ),
                  ],
                ),
              if (reference != null)
                Row(
                  children: [
                    for (final c in [p, reference!])
                      Expanded(
                        child: Column(
                          children: [
                            AspectRatio(
                              aspectRatio: c.value.aspectRatio,
                              child: VideoPlayer(c),
                            ),
                            VideoProgressIndicator(c, allowScrubbing: true),
                          ],
                        ),
                      ),
                  ],
                ),
              Wrap(
                children: [
                  TextButton(
                    onPressed: compare,
                    child: Text(
                      zh ? '选择本机对照片段' : 'Choose a local comparison clip',
                    ),
                  ),
                  if (reference != null)
                    TextButton(
                      onPressed: () async {
                        if (p.value.isPlaying || reference!.value.isPlaying) {
                          await Future.wait([p.pause(), reference!.pause()]);
                        } else {
                          await Future.wait([p.play(), reference!.play()]);
                        }
                        if (live) setState(() {});
                      },
                      child: Text(zh ? '同时播放 / 暂停' : 'Play / pause both'),
                    ),
                  if (reference != null)
                    TextButton(
                      onPressed: () async {
                        await closeReference();
                        if (live) setState(() {});
                      },
                      child: Text(zh ? '关闭对照' : 'Close comparison'),
                    ),
                ],
              ),

              if (drawing)
                Text(
                  zh
                      ? '在静止画面上点两次画线，点第三次量夹角。'
                      : 'Tap twice for a line or three times for an angle.',
                ),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () async {
                      await p.pause();
                      if (live) {
                        setState(() {
                          drawing = !drawing;
                          points = [];
                          anchor = p.value.position.inMilliseconds;
                        });
                      }
                    },
                    child: Text(
                      drawing
                          ? (zh ? '取消画线' : 'Cancel drawing')
                          : (zh ? '画线 / 量角' : 'Line / angle'),
                    ),
                  ),
                  if (drawing && points.length >= 2)
                    TextButton(
                      onPressed: saveMark,
                      child: Text(zh ? '保存到此刻' : 'Save at this time'),
                    ),
                ],
              ),
              for (final (i, raw) in marks.indexed)
                ListTile(
                  leading: const Icon(Icons.architecture),
                  title: Text('${zh ? '画面标记' : 'Frame mark'} ${i + 1}'),
                  onTap: () async {
                    final data = jsonDecode(raw) as Map;
                    await p.pause();
                    await p.seekTo(Duration(milliseconds: data['ms'] as int));
                    if (live) {
                      setState(() {
                        drawing = false;
                        points = [
                          for (final xy in data['xy'] as List)
                            Offset(
                              (xy[0] as num).toDouble(),
                              (xy[1] as num).toDouble(),
                            ),
                        ];
                      });
                    }
                  },
                ),
              Wrap(
                children: [
                  IconButton(
                    tooltip: zh ? '播放或暂停' : 'Play or pause',
                    onPressed: () async {
                      if (p.value.isPlaying) {
                        await p.pause();
                      } else {
                        setState(() {
                          drawing = false;
                          points = [];
                        });
                        await p.play();
                      }
                      if (live) setState(() {});
                    },
                    icon: Icon(
                      p.value.isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                  for (final speed in [0.25, 0.5, 1.0])
                    TextButton(
                      onPressed: () => p.setPlaybackSpeed(speed),
                      child: Text('$speed×'),
                    ),
                  TextButton(
                    onPressed: annotate,
                    child: Text(zh ? '标注此刻' : 'Annotate'),
                  ),
                ],
              ),
              for (final n in notes)
                ListTile(
                  title: Text(n.split('\t').skip(1).join('\t')),
                  leading: Text(
                    '${((int.tryParse(n.split('\t').first) ?? 0) / 1000).toStringAsFixed(1)} s',
                  ),
                  onTap: () => p.seekTo(
                    Duration(
                      milliseconds: int.tryParse(n.split('\t').first) ?? 0,
                    ),
                  ),
                ),
            ] else if (!busy && !stored)
              Wrap(
                children: [
                  if (!kIsWeb &&
                      {
                        TargetPlatform.android,
                        TargetPlatform.iOS,
                      }.contains(defaultTargetPlatform))
                    TextButton.icon(
                      onPressed: () => pick(true),
                      icon: const Icon(Icons.videocam),
                      label: Text(zh ? '拍摄此组' : 'Film this set'),
                    ),
                  TextButton.icon(
                    onPressed: () => pick(false),
                    icon: const Icon(Icons.video_file_outlined),
                    label: Text(zh ? '选择本地视频' : 'Choose local clip'),
                  ),
                ],
              ),
            if (!busy)
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: () => transfer(!stored),
                    icon: Icon(
                      stored ? Icons.file_download_outlined : Icons.restore,
                    ),
                    label: Text(
                      stored
                          ? (zh ? '备份原片和标注' : 'Back up video and notes')
                          : (zh ? '从备份恢复' : 'Restore clip backup'),
                    ),
                  ),
                  if (stored)
                    TextButton(
                      onPressed: () async {
                        final yes = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(
                              zh ? '删除视频和标注？' : 'Delete this clip and notes?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(zh ? '取消' : 'Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(zh ? '删除' : 'Delete'),
                              ),
                            ],
                          ),
                        );
                        if (yes != true || !live) return;
                        setState(() => busy = true);
                        try {
                          await closePlayer();
                          await deleteSetClip(widget.id);
                          if (live) {
                            points = [];
                            drawing = false;
                            await load();
                          }
                        } catch (_) {
                          if (live) {
                            setState(() {
                              busy = false;
                              error = zh
                                  ? '删除未完成，请重试。'
                                  : 'Deletion did not finish. Retry.';
                            });
                          }
                        }
                      },
                      child: Text(zh ? '删除' : 'Delete'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
