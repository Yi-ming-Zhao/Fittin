import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/auth_provider.dart';
import '../../data/set_clip.dart';

/// Only mounted after the athlete explicitly opens capture. Audio is off.
class SetCameraCapture extends ConsumerStatefulWidget {
  const SetCameraCapture({
    super.key,
    required this.owner,
    required this.zh,
    this.discover = availableCameras,
  });
  final Future<List<CameraDescription>> Function() discover;
  final String? owner;
  final bool zh;
  @override
  ConsumerState<SetCameraCapture> createState() => _CaptureState();
}

class _CaptureState extends ConsumerState<SetCameraCapture>
    with WidgetsBindingObserver {
  CameraController? camera;
  XFile? clip;
  bool prompting = false;
  String? error;
  int fps = 0, epoch = 0;
  bool busy = false, foreground = true;
  // Serialize native operations: permission dialogs and background events may
  // arrive while initialize/start/stop is still completing.
  Future<void> queue = Future.value();
  String t(String zh, String en) => widget.zh ? zh : en;
  bool get authorized =>
      mounted && ref.read(currentUserIdProvider) == widget.owner;
  Future<void> enqueue(Future<void> Function() work) {
    final next = queue.then((_) => work());
    queue = next.catchError((Object _) {});
    return next;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    open();
  }

  void open() {
    final op = ++epoch;
    if (mounted) {
      setState(() {
        busy = true;
        error = null;
      });
    }
    enqueue(() async {
      CameraController? created;
      try {
        final old = camera;
        camera = null;
        await old?.dispose();
        if (!authorized || !foreground || op != epoch) return;
        final devices = await widget.discover().timeout(
          const Duration(seconds: 15),
        );
        if (devices.isEmpty) throw StateError('no camera');
        if (!authorized || !foreground || op != epoch) return;
        final device = devices.firstWhere(
          (d) => d.lensDirection == CameraLensDirection.back,
          orElse: () => devices.first,
        );
        created = CameraController(
          device,
          ResolutionPreset.high,
          enableAudio: false,
          fps: fps == 0 ? null : fps,
        );
        await created.initialize();
        if (!authorized || !foreground || op != epoch) return;
        camera = created;
        created = null;
      } catch (_) {
        if (authorized && op == epoch) {
          error = t(
            '相机未就绪。请检查相机权限，或改用标准帧率。',
            'Camera unavailable. Check permission or try the standard frame rate.',
          );
        }
      } finally {
        await created?.dispose();
        if (authorized && op == epoch) setState(() => busy = false);
      }
    });
  }

  void toggleCapture() {
    final c = camera;
    if (busy || c == null || !foreground || !authorized) return;
    setState(() => busy = true);
    enqueue(() async {
      try {
        if (!authorized || c != camera || !foreground) return;
        if (c.value.isRecordingVideo) {
          final result = await c.stopVideoRecording();
          if (authorized) {
            clip = result;
          } else {
            await discardCameraScratch(result);
          }
        } else {
          await c.startVideoRecording();
        }
      } catch (_) {
        if (authorized) {
          error = t(
            '未能完成录像。请检查空间或改用标准帧率。',
            'Recording failed. Check storage or try the standard frame rate.',
          );
        }
      } finally {
        if (authorized) setState(() => busy = false);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      foreground = false;
      epoch++;
      enqueue(() async {
        final c = camera;
        camera = null;
        try {
          if (c != null && c.value.isRecordingVideo) {
            final result = await c.stopVideoRecording();
            if (authorized) {
              clip = result;
            } else {
              await discardCameraScratch(result);
            }
          }
        } catch (_) {
          if (authorized) {
            error = t(
              '录像被系统中断，未能保留片段。',
              'The system interrupted this video before it could be saved.',
            );
          }
        } finally {
          await c?.dispose();
          if (mounted) setState(() => busy = false);
        }
      });
    } else if (state == AppLifecycleState.resumed && !foreground) {
      foreground = true;
      enqueue(() async {
        if (authorized && clip == null && camera == null) open();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final abandoned = clip;
    if (abandoned != null) discardCameraScratch(abandoned);
    epoch++;
    enqueue(() async {
      final c = camera;
      camera = null;
      await c?.dispose();
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentUserIdProvider) != widget.owner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      });
      return const SizedBox.shrink();
    }
    final c = camera, ready = clip;
    final recording = c?.value.isRecordingVideo ?? false;
    return PopScope(
      canPop: !recording && ready == null,
      onPopInvokedWithResult: (popped, _) async {
        if (popped || recording || ready == null || prompting || !authorized) {
          return;
        }
        prompting = true;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(t('放弃未保存的录像？', 'Discard this unsaved clip?')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('保留', 'Keep')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t('放弃', 'Discard')),
              ),
            ],
          ),
        );
        prompting = false;
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(t('本组录像', 'Film this set'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (ready == null && c != null && c.value.isInitialized)
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .48,
                    ),
                    child: AspectRatio(
                      aspectRatio:
                          MediaQuery.orientationOf(context) ==
                              Orientation.portrait
                          ? 1 / c.value.aspectRatio
                          : c.value.aspectRatio,
                      child: CameraPreview(
                        c,
                        child: IgnorePointer(
                          child: CustomPaint(painter: const _FrameGuide()),
                        ),
                      ),
                    ),
                  ),
                ),
              if (ready == null && !recording) ...[
                DropdownButtonFormField<int>(
                  initialValue: fps,
                  decoration: InputDecoration(
                    labelText: t('请求拍摄帧率', 'Requested frame rate'),
                  ),
                  items: [0, 60, 120, 240]
                      .map(
                        (n) => DropdownMenuItem(
                          value: n,
                          child: Text(n == 0 ? t('标准', 'Standard') : '$n fps'),
                        ),
                      )
                      .toList(),
                  onChanged: busy
                      ? null
                      : (v) {
                          if (v != null) {
                            fps = v;
                            open();
                          }
                        },
                ),
                Text(
                  t(
                    '静音拍摄。回放显示文件的实际帧率；高帧率取决于设备。',
                    'Silent video. Playback uses the file’s actual frame rate; high-speed capture depends on your device.',
                  ),
                ),
              ],
              if (error != null) Text(error!),
              if (busy) const LinearProgressIndicator(),
              if (ready != null)
                FilledButton.icon(
                  icon: const Icon(Icons.check),
                  label: Text(t('将此片段保存到本组', 'Save this clip to the set')),
                  onPressed: () {
                    clip = null;
                    Navigator.pop(context, ready);
                  },
                )
              else if (c != null)
                FilledButton.icon(
                  onPressed: busy ? null : toggleCapture,
                  icon: Icon(recording ? Icons.stop : Icons.videocam),
                  label: Text(
                    recording
                        ? t('结束录像', 'Stop recording')
                        : t('开始录像', 'Start recording'),
                  ),
                )
              else if (!busy)
                OutlinedButton(onPressed: open, child: Text(t('重试', 'Retry'))),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrameGuide extends CustomPainter {
  const _FrameGuide();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white54
      ..strokeWidth = 1;
    for (final f in [1 / 3, 2 / 3]) {
      canvas.drawLine(
        Offset(size.width * f, 0),
        Offset(size.width * f, size.height),
        p,
      );
      canvas.drawLine(
        Offset(0, size.height * f),
        Offset(size.width, size.height * f),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_FrameGuide oldDelegate) => false;
}
