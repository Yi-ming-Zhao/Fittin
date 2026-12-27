/// The newest version, as the releases page of the app says it.
library;

import 'dart:convert';

const releasesPage = 'https://github.com/Yi-ming-Zhao/Fittin/releases';
final newestRelease = Uri.parse('https://api.github.com/repos/Yi-ming-Zhao/Fittin/releases/latest');

class Release {
  const Release({required this.version, required this.page, this.android});

  /// Without the `v` of its tag.
  final String version;
  final Uri page;

  /// The Android package, when it has one.
  final Uri? android;

  /// Reads the answer of GitHub. Throws a [FormatException] when it is something else.
  factory Release.parse(String text) {
    final json = jsonDecode(text);
    if (json case {'tag_name': final String tag, 'html_url': final String page}) {
      Uri? android;
      if (json['assets'] case final List<Object?> assets) {
        for (final asset in assets) {
          if (asset case {'name': final String name, 'browser_download_url': final String url}
              when name.endsWith('.apk')) {
            android ??= _ours(url);
          }
        }
      }
      return Release(
        version: tag.startsWith('v') ? tag.substring(1) : tag,
        page: _ours(page) ?? Uri.parse(releasesPage),
        android: android,
      );
    }
    throw const FormatException('not a release');
  }

  /// Only a page of GitHub is opened, whatever the answer says.
  static Uri? _ours(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host == 'github.com' ? uri : null;
  }
}

/// Whether [version] comes after [than]: 1.10.0 after 1.9.2, and 2.0.0 after 2.0.0-dev.1.
bool isNewer(String version, {required String than}) {
  (List<int>, String) read(String text) {
    final [release, ...rest] = text.split('+').first.split('-');
    return ([for (final part in release.split('.')) int.tryParse(part) ?? 0], rest.join('-'));
  }

  final (one, before) = read(version);
  final (two, beforeTwo) = read(than);
  for (var i = 0; i < one.length || i < two.length; i++) {
    final a = i < one.length ? one[i] : 0, b = i < two.length ? two[i] : 0;
    if (a != b) return a > b;
  }
  // A version without a word after it is the finished one.
  if (before.isEmpty || beforeTwo.isEmpty) return before.isEmpty && beforeTwo.isNotEmpty;
  return before.compareTo(beforeTwo) > 0;
}
