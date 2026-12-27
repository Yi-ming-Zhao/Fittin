/// Overrides for preview and screenshot builds, read from the page's address on the web
/// (and in debug builds): `?screen=gallery&section=numbers`, `?lang=zh`,
/// `?palette=porcelainInk`, `?textScale=1.3`, `?tab=me`, `?demo=1` (see [Demo]). Nothing
/// here is ever saved.
library;

import 'package:flutter/foundation.dart';

import '../design/palettes.dart';

/// A made-up lifter in memory, in web builds with FITTIN_DEMO=1. The site's own database
/// and prefs are not touched.
enum Demo {
  /// `?demo=1`: nine weeks of training and a workout open since 25 minutes.
  open,

  /// `?demo=next`: the same without the open workout.
  next,

  /// `?demo=empty`: nothing yet, as after installing.
  empty;

  static Demo? parse(String? text) => switch (text) {
    null => null,
    'next' => next,
    'empty' => empty,
    _ => open,
  };
}

/// `&account=in` with a demo: the account on a server in memory, and how it is.
enum AccountPreview {
  out('out'),
  signedIn('in'),
  syncing('syncing'),
  offline('offline'),
  broken('broken'),

  /// Changed on two devices.
  twice('twice'),

  /// Signed out by the server.
  again('again'),

  /// The data is somebody else's.
  other('other');

  const AccountPreview(this.word);
  final String word;

  static AccountPreview? parse(String? word) =>
      values.where((value) => value.word == word).firstOrNull;
}

@immutable
class Preview {
  const Preview({
    this.screen,
    this.section,
    this.language,
    this.palette,
    this.textScale,
    this.tab,
    this.demo,
    this.loading = false,
    this.failing = false,
    this.account,
  });

  /// `gallery`, or null for the app.
  final String? screen;

  /// The gallery's section, or null for all of them.
  final String? section;
  final String? language;
  final String? palette;
  final double? textScale;

  /// The tab the shell opens on: today, plans, ai, pr, body, me.
  final String? tab;

  /// Web only.
  final Demo? demo;

  /// `&loading=1` with a demo: screens stay in their loading state.
  final bool loading;

  /// `&failing=1` with a demo: what a screen asks for itself is refused.
  final bool failing;

  /// Null: no server, as in this version.
  final AccountPreview? account;

  bool get any =>
      screen != null ||
      language != null ||
      palette != null ||
      textScale != null ||
      tab != null ||
      demo != null;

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
      demo: kIsWeb ? Demo.parse(query['demo']) : null,
      loading: query['loading'] == '1',
      failing: query['failing'] == '1',
      account: AccountPreview.parse(query['account']),
    );
  }
}
