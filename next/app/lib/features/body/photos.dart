/// Progress photos: adding one, reading its file, and the picture itself.
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/phone.dart';
import 'body_api.dart';
import 'body_strings.dart';

/// Takes or chooses a photo and keeps it. Null when nothing was added.
Future<List<PhotoCard>?> addPhoto(BuildContext context) async {
  final app = context.appRead;
  final w = BodyStrings(app.s);
  final files = app.phone.photos;
  var camera = false;
  if (files.hasCamera) {
    final chosen = await showFittinSheet<bool>(
      context,
      eyebrow: w.photos,
      title: w.addPhoto,
      builder: (sheet) => RowGroup(
        children: [
          SettingsRow(
            key: const Key('photo-camera'),
            icon: Icons.photo_camera_outlined,
            label: w.camera,
            onTap: () => Navigator.of(sheet).pop(true),
          ),
          SettingsRow(
            key: const Key('photo-gallery'),
            icon: Icons.photo_library_outlined,
            label: w.gallery,
            onTap: () => Navigator.of(sheet).pop(false),
          ),
        ],
      ),
    );
    if (chosen == null || !context.mounted) return null;
    camera = chosen;
  }
  final Uint8List? bytes;
  try {
    bytes = await files.pick(camera: camera);
  } on PhotoDenied {
    app.say(camera ? w.cameraDenied : w.photosDenied);
    return null;
  }
  if (bytes == null || !context.mounted) return null;
  // The file of a chosen photo does not say when it was taken.
  final now = DateTime.now();
  final day = camera
      ? now
      : await showDatePicker(
          context: context,
          helpText: w.whenTaken,
          initialDate: now,
          firstDate: DateTime(2000),
          lastDate: now,
        );
  if (day == null) return null;
  final same = day.year == now.year && day.month == now.month && day.day == now.day;
  return keepPhoto(app, bytes, same ? now : DateTime(day.year, day.month, day.day, 12));
}

/// Writes the file first and then tells the core, so that the core never knows of a photo
/// that is not there.
Future<List<PhotoCard>?> keepPhoto(AppState app, Uint8List bytes, DateTime taken) async {
  final id = newId();
  final w = BodyStrings(app.s);
  try {
    final image = await ui.ImmutableBuffer.fromUint8List(bytes);
    final size = await ui.ImageDescriptor.encoded(image);
    final photo = PhotoCard(
      id: id,
      at: taken.millisecondsSinceEpoch.toDouble(),
      bytes: bytes.length.toDouble(),
      digest: sha256.convert(bytes).toString(),
      width: size.width,
      height: size.height,
      weight: null,
    );
    size.dispose();
    await app.phone.photos.save(id, bytes);
    return await app.attempt(() => app.core.savePhoto(photo));
  } on Exception {
    app.say(w.photoFailed);
    return null;
  }
}

/// The picture of a photo, cut to the frame it is given.
class PhotoImage extends StatefulWidget {
  const PhotoImage({super.key, required this.photo, this.fit = BoxFit.cover});

  final PhotoCard photo;
  final BoxFit fit;

  @override
  State<PhotoImage> createState() => _PhotoImageState();
}

class _PhotoImageState extends State<PhotoImage> {
  Future<Uint8List?>? _bytes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bytes ??= context.appRead.phone.photos.read(widget.photo.id);
  }

  @override
  void didUpdateWidget(PhotoImage old) {
    super.didUpdateWidget(old);
    if (old.photo.id != widget.photo.id) {
      _bytes = context.appRead.phone.photos.read(widget.photo.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final w = BodyStrings(context.s);
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: widget.fit,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            semanticLabel: photoText(context, widget.photo),
            errorBuilder: (_, _, _) => _gone(t, w),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return ColoredBox(color: t.inkFill);
        }
        return _gone(t, w);
      },
    );
  }

  Widget _gone(FittinTheme t, BodyStrings w) => ColoredBox(
    color: t.inkFill,
    child: Center(
      child: Icon(Icons.image_not_supported_outlined, color: t.fgMuted, semanticLabel: w.photoGone),
    ),
  );
}

/// "18 Dec 2026 · 81.4 kg".
String photoText(BuildContext context, PhotoCard photo) {
  final app = context.appRead;
  final date = dateText(app.s, photo.at);
  final weight = photo.weight;
  return weight == null ? date : '$date · ${number(weight)}';
}
