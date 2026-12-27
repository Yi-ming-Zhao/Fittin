/// All progress photos: two of them compared, and the rest to choose from.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_api.dart';
import 'body_strings.dart';
import 'photo_compare.dart';
import 'photos.dart';
import 'photos_section.dart';

class PhotosScreen extends StatefulWidget {
  const PhotosScreen({super.key, required this.unit});

  /// Of the weights: kg or lb.
  final String unit;

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  List<PhotoCard>? _photos;

  /// The two that are compared, by id; the first and the last until the lifter chooses.
  String? _before, _after;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    _show(await app.attempt(app.core.photos, retry: again(_load)));
  }

  void _show(List<PhotoCard>? photos) {
    if (mounted && photos != null) setState(() => _photos = photos);
  }

  PhotoCard _of(String? id, PhotoCard otherwise) =>
      _photos!.where((photo) => photo.id == id).firstOrNull ?? otherwise;

  Future<void> _open(PhotoCard photo) async {
    final w = BodyStrings(context.appRead.s);
    final many = _photos!.length > 1;
    final chosen = await showFittinSheet<_Choice>(
      context,
      eyebrow: photo.weight == null ? w.photos : '${number(photo.weight!)} ${widget.unit}',
      title: dateText(context.appRead.s, photo.at),
      tall: true,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.card),
              child: InteractiveViewer(
                maxScale: 5,
                child: PhotoImage(photo: photo, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: Space.x4),
          if (many)
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    key: const Key('photo-before'),
                    label: w.useBefore,
                    height: Targets.min,
                    onPressed: () => Navigator.of(sheet).pop(_Choice.before),
                  ),
                ),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: SecondaryButton(
                    key: const Key('photo-after'),
                    label: w.useAfter,
                    height: Targets.min,
                    onPressed: () => Navigator.of(sheet).pop(_Choice.after),
                  ),
                ),
              ],
            ),
          TextAction(
            key: const Key('photo-delete'),
            label: w.delete,
            icon: Icons.delete_outline_rounded,
            onPressed: () => Navigator.of(sheet).pop(_Choice.delete),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (chosen) {
      case _Choice.before:
        setState(() => _before = photo.id);
      case _Choice.after:
        setState(() => _after = photo.id);
      case _Choice.delete:
        await _delete(photo);
      case null:
    }
  }

  Future<void> _delete(PhotoCard photo) async {
    final app = context.appRead;
    final w = BodyStrings(app.s);
    final sure = await showFittinDialog<bool>(
      context,
      title: w.photoDelete,
      body: w.photoDeleteBody,
      actions: [
        DialogAction(app.s.t('cancel'), false),
        DialogAction(w.delete, true, destructive: true),
      ],
    );
    if (sure != true || !mounted) return;
    // The core first: a file without an entry is only a file, an entry without a file is a
    // hole on the page.
    final left = await app.attempt(() => app.core.deletePhoto(photo.id));
    if (left == null) return;
    await app.phone.photos.delete(photo.id);
    _show(left);
  }

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final t = context.tokens;
    final photos = _photos;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          eyebrow: w.onlyHere,
          title: w.photos,
          back: true,
          trailing: [
            GlassIconButton(
              key: const Key('add-photo-all'),
              icon: Icons.photo_camera_outlined,
              tooltip: w.addPhoto,
              onPressed: () async => _show(await addPhoto(context)),
            ),
          ],
        ),
        if (photos == null)
          const SkeletonCard(height: 420)
        else if (photos.isEmpty)
          FittinCard(
            child: EmptyState(
              icon: Icons.photo_camera_outlined,
              title: w.photosEmpty,
              body: w.photosEmptyBody,
              action: w.addPhoto,
              onAction: () async => _show(await addPhoto(context)),
            ),
          )
        else ...[
          if (photos.length > 1) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.card),
              child: PhotoCompare(
                before: _of(_before, photos.last),
                after: _of(_after, photos.first),
                unit: widget.unit,
              ),
            ),
            const SizedBox(height: Space.x3),
            PhotoDifference(
              before: _of(_before, photos.last),
              after: _of(_after, photos.first),
              unit: widget.unit,
            ),
            const SizedBox(height: Space.x5),
          ],
          GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: Space.x2,
            crossAxisSpacing: Space.x2,
            childAspectRatio: 3 / 4,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final photo in photos)
                Pressable(
                  key: Key('photo-${photo.id}'),
                  onTap: () => _open(photo),
                  borderRadius: BorderRadius.circular(Radii.inner),
                  semanticLabel: photoText(context, photo),
                  excludeChildSemantics: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.inner),
                    child: Column(
                      children: [
                        Expanded(child: PhotoImage(photo: photo)),
                        Container(
                          width: double.infinity,
                          color: t.surface,
                          padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 6),
                          child: Text(
                            shortDateText(context.s, at(photo.at)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.eyebrow.copyWith(letterSpacing: 0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

enum _Choice { before, after, delete }
