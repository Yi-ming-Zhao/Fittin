import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/application/supabase_bootstrap.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/models/body_metric_collection.dart';
import 'package:fittin_v2/src/data/models/template_collection.dart';
import 'package:fittin_v2/src/data/models/workout_log_collection.dart';
import 'package:fittin_v2/src/data/remote/local_file_reader.dart';
import 'package:fittin_v2/src/data/remote/progress_photo_cache.dart';
import 'package:fittin_v2/src/data/remote/supabase_serializers.dart';

final supabaseRemoteRepositoryProvider = Provider<SupabaseRemoteRepository>((
  ref,
) {
  final bootstrap = ref.watch(supabaseBootstrapProvider);
  final owner = ref.watch(currentUserIdProvider);
  if (!bootstrap.isConfigured || owner == null) {
    return SupabaseRemoteRepository.unavailable();
  }
  final auth = ref.watch(authRepositoryProvider);
  final repository = SupabaseRemoteRepository.http(
    baseUrl: bootstrap.url,
    ownerUserId: owner,
    accessTokenLoader: auth.currentAccessToken,
    accessTokenRefresher: (failedAccessToken) =>
        auth.refreshAccessToken(failedAccessToken: failedAccessToken),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

typedef AccessTokenLoader = Future<String?> Function();
typedef AccessTokenRefresher =
    Future<String?> Function(String failedAccessToken);

class SupabaseRemoteRepository {
  SupabaseRemoteRepository.unavailable()
    : _baseUrl = null,
      _ownerUserId = null,
      _httpClient = null,
      _accessTokenLoader = null,
      _accessTokenRefresher = null,
      _ownsClient = false;

  SupabaseRemoteRepository.http({
    required String baseUrl,
    String? ownerUserId,
    required AccessTokenLoader accessTokenLoader,
    AccessTokenRefresher? accessTokenRefresher,
    http.Client? httpClient,
  }) : _baseUrl = baseUrl,
       _ownerUserId = ownerUserId,
       _httpClient = httpClient ?? http.Client(),
       _accessTokenLoader = accessTokenLoader,
       _accessTokenRefresher = accessTokenRefresher,
       _ownsClient = httpClient == null;

  final String? _baseUrl;
  final String? _ownerUserId;
  final http.Client? _httpClient;
  final AccessTokenLoader? _accessTokenLoader;
  final AccessTokenRefresher? _accessTokenRefresher;
  final bool _ownsClient;
  static const requestTimeout = Duration(seconds: 12);

  bool get isAvailable => _baseUrl != null;

  void dispose() {
    if (_ownsClient) {
      _httpClient?.close();
    }
  }

  String get _requireBaseUrl {
    final baseUrl = _baseUrl;
    if (baseUrl == null) {
      throw StateError('Remote repository is unavailable.');
    }
    return baseUrl;
  }

  http.Client get _requireClient {
    final client = _httpClient;
    if (client == null) {
      throw StateError('Remote repository is unavailable.');
    }
    return client;
  }

  Future<void> upsertPlan(TemplateCollection collection) async {
    await upsertRow(table: 'plans', row: planRowFromCollection(collection));
  }

  /// Separate, explicit location transfer. Never called by ordinary sync.
  Future<http.Response> privateRouteRequest({
    required String method,
    required String id,
    required String suffix,
    required String expectedOwner,
    String? body,
    int? version,
    String? after,
  }) async {
    final inventory = id.isEmpty && suffix.isEmpty && method == 'GET';
    if (!inventory &&
        (!RegExp(r'^cardio-record:[a-fA-F0-9-]{36}$').hasMatch(id) ||
            !(suffix == 'manifest' ||
                RegExp(r'^chunks/[a-f0-9]{64}$').hasMatch(suffix)) ||
            !const {'GET', 'PUT', 'DELETE'}.contains(method))) {
      throw const FormatException('Invalid private route request.');
    }
    final uri =
        Uri.parse(
          inventory
              ? '$_requireBaseUrl/v1/private-routes/'
              : '$_requireBaseUrl/v1/private-routes/${Uri.encodeComponent(id)}/$suffix',
        ).replace(
          queryParameters: {
            if (version != null) 'version': '$version',
            if (inventory && after != null) 'after': after,
          },
        );
    final response = await _sendAuthenticated((headers) {
      // Loading/refreshing a token may overlap account switching. Check the
      // actual token used for every attempt, not merely the UI's earlier owner.
      try {
        final token = headers['Authorization']?.substring(7) ?? '';
        final claims = jsonDecode(
          utf8.decode(
            base64Url.decode(base64Url.normalize(token.split('.')[1])),
          ),
        );
        if (claims is! Map || claims['sub'] != expectedOwner) {
          throw const FormatException();
        }
      } catch (_) {
        throw const RemoteRepositoryException(
          'Sign in to the original account before transferring a route.',
        );
      }
      return _guardRequest(
        () => switch (method) {
          'PUT' => _requireClient.put(uri, headers: headers, body: body),
          'DELETE' => _requireClient.delete(uri, headers: headers),
          _ => _requireClient.get(uri, headers: headers),
        },
      );
    });
    if (response.statusCode == 404 && method == 'GET') return response;
    _ensureSuccess(response, _decodeJson(response));
    return response;
  }

  Future<void> upsertInstance(StoredTrainingInstance instance) async {
    await upsertRow(
      table: 'plan_instances',
      row: instanceRowFromStored(instance),
    );
  }

  Future<void> upsertWorkoutLog(WorkoutLogCollection collection) async {
    await upsertRow(
      table: 'workout_logs',
      row: workoutLogRowFromCollection(collection),
    );
  }

  Future<void> upsertBodyMetric(BodyMetricCollection collection) async {
    await upsertRow(
      table: 'body_metrics',
      row: bodyMetricRowFromCollection(collection),
    );
  }

  Future<String> uploadProgressPhoto({
    required String userId,
    required String photoId,
    required String localFilePath,
  }) async {
    final bytes = await readLocalFileBytes(localFilePath);
    final response = await _sendAuthenticated((headers) {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_requireBaseUrl/v1/files/progress-photos'),
      );
      request.headers.addAll(headers);
      request.fields['userId'] = userId;
      request.fields['photoId'] = photoId;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: '$photoId.jpg'),
      );
      return _sendMultipart(request);
    });
    final payload = _decodeJson(response);
    _ensureSuccess(response, payload);
    final storagePath = payload['storagePath'] as String?;
    if (storagePath == null || storagePath.isEmpty) {
      throw StateError('Backend file upload did not return storagePath.');
    }
    return storagePath;
  }

  Future<List<int>> downloadProgressPhoto(String photoId) async {
    final response = await _sendAuthenticated(
      (headers) => _guardRequest(
        () => _requireClient.get(
          Uri.parse('$_requireBaseUrl/v1/files/progress-photos/$photoId'),
          headers: headers,
        ),
      ),
      contentType: false,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _ensureSuccess(response, _decodeJson(response));
    }
    return response.bodyBytes;
  }

  Future<String> downloadProgressPhotoToLocal(String photoId) async {
    final bytes = await downloadProgressPhoto(photoId);
    return cacheProgressPhotoBytes(photoId, bytes);
  }

  Future<void> upsertProgressPhotoMetadata({
    required ProgressPhotoCollection collection,
    required String storagePath,
  }) async {
    await upsertRow(
      table: 'progress_photos',
      row: progressPhotoRowFromCollection(collection, storagePath: storagePath),
    );
  }

  Future<void> deleteById({
    required String table,
    required String id,
    int? version,
    String? deviceId,
  }) async {
    final response = await _sendAuthenticated(
      (headers) => _guardRequest(
        () => _requireClient.delete(
          Uri.parse('$_requireBaseUrl/v1/sync/$table/$id').replace(
            queryParameters: {
              if (version != null) 'version': '$version',
              if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
            },
          ),
          headers: headers,
        ),
      ),
    );
    // A record created and deleted offline may never have reached the server.
    // Only accept the authenticated API's explicit record-level not-found.
    if (_ownerUserId != null &&
        response.statusCode == 404 &&
        _decodeJson(response)['code'] == 'not_found') {
      return;
    }
    _requireWriteReceipt(
      response,
      table,
      id,
      owner: _ownerUserId,
      deleted: true,
    );
  }

  Future<void> upsertRow({
    required String table,
    required Map<String, dynamic> row,
  }) async {
    final response = await _sendAuthenticated(
      (headers) => _guardRequest(
        () => _requireClient.post(
          // An old server must reject a conditional write rather than
          // ignoring its editing base and overwriting another device's work.
          Uri.parse(
            table == 'plans' && row.containsKey('base_version')
                ? '$_requireBaseUrl/v1/sync/conditional/plans'
                : '$_requireBaseUrl/v1/sync/upsert/$table',
          ),
          headers: headers,
          body: jsonEncode(row),
        ),
      ),
    );
    _requireWriteReceipt(response, table, row['id'], owner: row['user_id']);
  }

  void _requireWriteReceipt(
    http.Response response,
    String table,
    Object? id, {
    Object? owner,
    bool deleted = false,
  }) {
    final payload = _decodeJson(response);
    _ensureSuccess(response, payload);
    final saved = payload['row'];
    if (payload['table'] != table ||
        id == null ||
        saved is! Map ||
        saved['id'] != id ||
        (owner != null && saved['user_id'] != owner) ||
        (deleted && saved['deleted_at'] == null)) {
      throw const RemoteRepositoryException(
        'Missing or mismatched sync receipt. Your change is still queued.',
        code: 'invalid_sync_response',
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchRows({
    required String table,
    required String userId,
    String timestampColumn = 'updated_at',
    DateTime? since,
  }) async {
    final results = <Map<String, dynamic>>[];
    String? cursorUpdatedAt;
    String? cursorId;
    final seenCursors = <(String, String)>{};
    do {
      final uri = Uri.parse('$_requireBaseUrl/v1/sync/$table').replace(
        queryParameters: {
          'userId': userId,
          'timestampColumn': timestampColumn,
          'limit': '200',
          if (since != null) 'since': since.toUtc().toIso8601String(),
          if (cursorUpdatedAt != null) 'cursorUpdatedAt': cursorUpdatedAt,
          if (cursorId != null) 'cursorId': cursorId,
        },
      );
      final response = await _sendAuthenticated(
        (headers) =>
            _guardRequest(() => _requireClient.get(uri, headers: headers)),
      );
      final payload = _decodeJson(response);
      _ensureSuccess(response, payload);
      final rows = payload['rows'];
      if (payload['table'] != table ||
          payload['hasMore'] is! bool ||
          rows is! List ||
          rows.any((row) => row is! Map || row['user_id'] != userId)) {
        throw const RemoteRepositoryException(
          'Invalid sync page.',
          code: 'invalid_sync_response',
        );
      }
      results.addAll(
        rows.cast<Map>().map((row) => row.cast<String, dynamic>()),
      );
      final nextCursor = payload['nextCursor'];
      if (payload['hasMore'] == true) {
        final nextAt = nextCursor is Map ? nextCursor['updatedAt'] : null;
        final nextId = nextCursor is Map ? nextCursor['id'] : null;
        if (nextAt is! String ||
            nextId is! String ||
            rows.isEmpty ||
            nextId.isEmpty ||
            DateTime.tryParse(nextAt) == null ||
            !seenCursors.add((nextAt, nextId))) {
          throw const RemoteRepositoryException(
            'Backend returned an invalid sync cursor.',
          );
        }
        cursorUpdatedAt = nextAt;
        cursorId = nextId;
      } else {
        cursorUpdatedAt = null;
        cursorId = null;
      }
    } while (cursorUpdatedAt != null);
    return results;
  }

  Map<String, String> _headersForToken(
    String? token, {
    bool contentType = true,
  }) {
    return {
      if (contentType) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> _sendAuthenticated(
    Future<http.Response> Function(Map<String, String> headers) request, {
    bool contentType = true,
  }) async {
    final token = await _accessTokenLoader?.call();
    _checkTokenOwner(token);
    var response = await request(
      _headersForToken(token, contentType: contentType),
    );
    final refresher = _accessTokenRefresher;
    if (response.statusCode != 401 ||
        refresher == null ||
        token == null ||
        token.isEmpty) {
      return response;
    }
    final refreshed = await refresher(token);
    if (refreshed == null || refreshed.isEmpty) return response;
    _checkTokenOwner(refreshed);
    response = await request(
      _headersForToken(refreshed, contentType: contentType),
    );
    return response;
  }

  // This client-side check prevents sending one account's pending changes
  // with another account's token. The backend still verifies the signature.
  void _checkTokenOwner(String? token) {
    if (_ownerUserId == null) return;
    try {
      final parts = token?.split('.');
      if (parts?.length == 3) {
        final claims = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts![1]))),
        );
        if (claims is Map && claims['sub'] == _ownerUserId) return;
      }
    } on FormatException {
      // Fail closed without including any portion of the token in the error.
    }
    throw const RemoteRepositoryException(
      'Account changed. Local changes remain queued.',
      code: 'sync_account_changed',
    );
  }

  Map<String, dynamic> _decodeJson(http.Response response) {
    if (response.body.isEmpty) {
      return const {};
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      return const {};
    }
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return {'rows': decoded};
  }

  void _ensureSuccess(http.Response response, Map<String, dynamic> payload) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    final message =
        payload['error'] as String? ??
        payload['message'] as String? ??
        'Backend request failed with status ${response.statusCode}.';
    throw RemoteRepositoryException(
      message,
      statusCode: response.statusCode,
      code: payload['code'] as String?,
    );
  }

  Future<http.Response> _guardRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(requestTimeout);
    } on TimeoutException {
      throw const RemoteRepositoryException(
        'Backend request timed out. Your local changes are still queued.',
        code: 'request_timeout',
      );
    } on http.ClientException {
      throw const RemoteRepositoryException(
        'Backend is unreachable. Your local changes are still queued.',
        code: 'network_unavailable',
      );
    }
  }

  Future<http.Response> _sendMultipart(http.MultipartRequest request) async {
    try {
      final streamed = await _requireClient
          .send(request)
          .timeout(requestTimeout);
      return await http.Response.fromStream(streamed).timeout(requestTimeout);
    } on TimeoutException {
      throw const RemoteRepositoryException(
        'Photo upload timed out. It will be retried.',
        code: 'request_timeout',
      );
    } on http.ClientException {
      throw const RemoteRepositoryException(
        'Backend is unreachable. The photo remains local.',
        code: 'network_unavailable',
      );
    }
  }
}

class RemoteRepositoryException implements Exception {
  const RemoteRepositoryException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  bool get isConflict => statusCode == 409 || code == 'sync_conflict';

  @override
  String toString() => message;
}
