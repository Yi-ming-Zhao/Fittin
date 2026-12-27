// The map relay of 1.6: what is sent, and that anything but a picture is no picture.
import 'dart:convert';
import 'dart:typed_data';

import 'package:fittin/platform/map_pictures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final asked = <http.Request>[];
  late List<http.Response> answers;

  http.Response picture({int size = 3, String type = 'image/png'}) =>
      http.Response.bytes(Uint8List(size), 200, headers: {'content-type': type});

  RelayMapPictures relay({
    String server = 'https://example.org/api/',
    String? token = 'old',
    Future<String?> Function()? refresh,
  }) => RelayMapPictures(
    server: Uri.parse(server),
    token: () => token,
    refresh: refresh,
    client: () => MockClient((request) async {
      asked.add(request);
      if (answers.isEmpty) throw http.ClientException('no network');
      return answers.removeAt(0);
    }),
  );
  Future<Uint8List?> load(RelayMapPictures maps) => maps.load(lat: 51.5, lon: -0.16, zoom: 14);

  setUp(() {
    asked.clear();
    answers = [];
  });

  test('one point and the zoom are sent, nothing else', () async {
    answers = [picture()];
    expect(await load(relay()), hasLength(3));
    final request = asked.single;
    expect(request.url.toString(), 'https://example.org/api/v1/maps/area');
    expect(request.headers['Authorization'], 'Bearer old');
    expect(jsonDecode(request.body), {'latitude': 51.5, 'longitude': -0.16, 'zoom': 14});
  });

  test('a refused token is renewed once', () async {
    answers = [http.Response('', 401), picture(type: 'image/jpeg; q=1')];
    expect(await load(relay(refresh: () async => 'new')), isNotNull);
    expect(asked.last.headers['Authorization'], 'Bearer new');
    answers = [http.Response('', 401), http.Response('', 401)];
    expect(await load(relay(refresh: () async => 'new')), isNull);
    answers = [http.Response('', 401)];
    expect(await load(relay(refresh: () async => null)), isNull);
    expect(asked, hasLength(5));
  });

  test('without an account, or without encryption, nothing is asked', () async {
    for (final maps in [relay(token: null), relay(server: 'http://example.org')]) {
      expect(maps.available, isFalse);
      expect(await load(maps), isNull);
    }
    expect(asked, isEmpty);
    expect(const NoMapPictures().available, isFalse);
  });

  test('what is not a picture is none', () async {
    for (final answer in [
      picture(type: 'text/html'),
      picture(size: 2 * 1024 * 1024 + 1),
      http.Response('', 500, headers: {'content-type': 'image/png'}),
    ]) {
      answers = [answer];
      expect(await load(relay()), isNull);
    }
    // The network is gone.
    answers = [];
    expect(await load(relay()), isNull);
  });
}
