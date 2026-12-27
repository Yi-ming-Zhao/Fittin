/// The progress photos on the body page: the first next to the last.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_api.dart';
import 'body_format.dart';
import 'body_strings.dart';
import 'photo_compare.dart';
import 'photos.dart';
import 'photos_screen.dart';

class PhotosSection extends StatefulWidget {
  const PhotosSection({super.key, required this.unit});

  /// Of the weights: kg or lb.
  final String unit;

  @override
  State<PhotosSection> createState() => _PhotosSectionState();
}

class _PhotosSectionState extends State<PhotosSection> {
  List<PhotoCard>? _photos;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// The weights on the photos follow what is measured.
  @override
  void didUpdateWidget(PhotosSection old) {
    super.didUpdateWidget(old);
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final photos = await app.attempt(app.core.photos, retry: again(_load));
    if (mounted && photos != null) setState(() => _photos = photos);
  }

  Future<void> _add() async {
    final photos = await addPhoto(context);
    if (mounted && photos != null) setState(() => _photos = photos);
  }

  Future<void> _all() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => PhotosScreen(unit: widget.unit)));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final photos = _photos ?? const [];
    final Widget content;
    if (_photos == null) {
      content = const SkeletonCard(height: 160);
    } else if (photos.isEmpty) {
      content = FittinCard(
        child: EmptyState(
          icon: Icons.photo_camera_outlined,
          title: w.photosEmpty,
          body: w.photosEmptyBody,
          action: w.addPhoto,
          onAction: _add,
        ),
      );
    } else if (photos.length == 1) {
      content = FittinCard(
        onTap: _all,
        padding: const EdgeInsets.all(Space.x3),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.inner),
              child: SizedBox(width: 104, height: 130, child: PhotoImage(photo: photos.single)),
            ),
            const SizedBox(width: Space.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateText(context.s, photos.single.at), style: type.heading),
                  const SizedBox(height: Space.x1),
                  Text(w.photosOne, style: type.label.copyWith(color: t.fgMuted)),
                  TextAction(
                    key: const Key('add-photo'),
                    label: w.addPhoto,
                    icon: Icons.photo_camera_outlined,
                    accent: true,
                    onPressed: _add,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      final (after, before) = (photos.first, photos.last);
      content = FittinCard(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhotoCompare(before: before, after: after, unit: widget.unit),
              Padding(
                padding: const EdgeInsets.only(left: Space.x4, right: Space.x2),
                child: Row(
                  children: [
                    Expanded(
                      child: PhotoDifference(before: before, after: after, unit: widget.unit),
                    ),
                    TextAction(
                      key: const Key('add-photo'),
                      label: w.addPhoto,
                      icon: Icons.photo_camera_outlined,
                      onPressed: _add,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          w.photos,
          top: TwoColumns.above(context, Space.section),
          linkKey: const Key('photos-all'),
          link: photos.isEmpty ? null : w.all,
          onLink: photos.isEmpty ? null : _all,
        ),
        content,
      ],
    );
  }
}

/// "▼ 3.1 kg · 10 weeks apart".
class PhotoDifference extends StatelessWidget {
  const PhotoDifference({super.key, required this.before, required this.after, required this.unit});

  final PhotoCard before, after;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final days = at(after.at).difference(at(before.at)).inDays.abs();
    final apart = w.apart(days);
    final from = before.weight, to = after.weight;
    if (from == null || to == null) {
      return Text(apart, style: context.type.label.copyWith(color: context.tokens.fgMuted));
    }
    return changeDelta(to - from, unit, over: apart, overShort: apart)!;
  }
}
