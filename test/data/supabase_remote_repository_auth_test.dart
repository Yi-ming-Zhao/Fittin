import 'package:fittin_v2/src/data/remote/supabase_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'photo downloads return original image bytes without decoding text',
    () async {
      const image = [0xff, 0xd8, 0xff, 0xe0, 0x00, 0x7f];
      final repository = SupabaseRemoteRepository.http(
        baseUrl: 'https://api.example.test',
        accessTokenLoader: () async => 'test-token',
        httpClient: MockClient(
          (request) async => http.Response.bytes(
            image,
            200,
            headers: {'content-type': 'image/jpeg; charset=utf-8'},
          ),
        ),
      );
      expect(await repository.downloadProgressPhoto('local-fixture'), image);
    },
  );
  test('authenticated backend request refreshes and retries one 401', () async {
    final authorizations = <String?>[];
    var requests = 0;
    var refreshes = 0;
    final repository = SupabaseRemoteRepository.http(
      baseUrl: 'https://api.example.test',
      accessTokenLoader: () async => 'expired-access',
      accessTokenRefresher: (failedAccessToken) async {
        expect(failedAccessToken, 'expired-access');
        refreshes += 1;
        return 'fresh-access';
      },
      httpClient: MockClient((request) async {
        requests += 1;
        authorizations.add(request.headers['authorization']);
        return requests == 1
            ? http.Response(
                '{"error":"expired","code":"access_token_expired"}',
                401,
              )
            : http.Response('{"table":"plans","row":{"id":"plan-1"}}', 200);
      }),
    );

    await repository.upsertRow(table: 'plans', row: const {'id': 'plan-1'});

    expect(requests, 2);
    expect(refreshes, 1);
    expect(authorizations, ['Bearer expired-access', 'Bearer fresh-access']);
  });

  test(
    'unexpected HTTP 200 never acknowledges a pending change or becomes an empty page',
    () async {
      final repo = SupabaseRemoteRepository.http(
        baseUrl: 'https://example.test',
        accessTokenLoader: () async => 'test',
        httpClient: MockClient(
          (_) async => http.Response('<html>Temporary page</html>', 200),
        ),
      );
      final failure = throwsA(
        isA<RemoteRepositoryException>().having(
          (e) => e.code,
          'code',
          'invalid_sync_response',
        ),
      );
      await expectLater(
        repo.upsertRow(table: 'plans', row: {'id': 'one'}),
        failure,
      );
      await expectLater(repo.deleteById(table: 'plans', id: 'one'), failure);
      await expectLater(repo.fetchRows(table: 'plans', userId: 'a'), failure);
    },
  );

  test(
    'a repeated page cursor stops without applying partial sync results',
    () async {
      var calls = 0;
      final repo = SupabaseRemoteRepository.http(
        baseUrl: 'https://example.test',
        accessTokenLoader: () async => 'test',
        httpClient: MockClient((_) async {
          calls++;
          expect(calls, lessThanOrEqualTo(2));
          return http.Response(
            '{"table":"plans","rows":[{"id":"a","user_id":"u"}],"hasMore":true,"nextCursor":{"updatedAt":"2026-01-01","id":"a"}}',
            200,
          );
        }),
      );
      await expectLater(
        repo.fetchRows(table: 'plans', userId: 'u'),
        throwsA(isA<RemoteRepositoryException>()),
      );
      expect(calls, 2);
    },
  );

  test('authenticated backend request never retries a second 401', () async {
    var requests = 0;
    final repository = SupabaseRemoteRepository.http(
      baseUrl: 'https://api.example.test',
      accessTokenLoader: () async => 'expired-access',
      accessTokenRefresher: (_) async => 'fresh-access',
      httpClient: MockClient((request) async {
        requests += 1;
        return http.Response(
          '{"error":"revoked","code":"session_revoked"}',
          401,
        );
      }),
    );

    await expectLater(
      repository.upsertRow(table: 'plans', row: const {'id': 'plan-1'}),
      throwsA(
        isA<RemoteRepositoryException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
    expect(requests, 2);
  });
}
