/// Overrides for preview and screenshot builds, read from the page's address on the web
/// (and in debug builds): `?screen=gallery&section=numbers`, `?lang=zh`,
/// `?palette=porcelainInk`, `?textScale=1.3`, `?tab=me`. Nothing here is ever saved.
library;

import 'package:flutter/foundation.dart';

import '../design/palettes.dart';

@immutable
class Preview {
  const Preview({this.screen, this.section, this.language, this.palette, this.textScale, this.tab});

  /// `gallery`, or null for the app.
  final String? screen;

  /// The gallery's section, or null for all of them.
  final String? section;
  final String? language;
  final String? palette;
  final double? textScale;

  /// The tab the shell opens on: today, plans, ai, pr, body, me.
  final String? tab;

  bool get any =>
      screen != null || language != null || palette != null || textScale != null || tab != null;

  static const none = Preview();

  /// What the address asks for. Native release builds ignore it.
  static final Preview current = kIsWeb || kDebugMode ? parse(Uri.base) : none;

  static Preview parse(Uri uri) {
    final query = uri.queryParameters;
    final lang = query['lang'];
    final palette = query['palette'];
    final scale = double.tryParse(query['textScale'] ?? '');
    return Preview(
      screen: query['screen'],
      section: query['section'],
      language: lang == 'en' || lang == 'zh' ? lang : null,
      palette: palette != null && FittinPaletteRegistry.tryDecode(palette) != null ? palette : null,
      textScale: scale != null && scale >= 0.8 && scale <= 2 ? scale : null,
      tab: query['tab'],
    );
  }
}

/// The settings show a link to the gallery in debug and preview builds.
bool get showGalleryLink => Preview.current.any;
