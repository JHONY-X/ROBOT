import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_storage.dart';
import 'offline_sync_manager.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final dynamic details;

  const ApiException(this.statusCode, this.message, {this.details});

  @override
  String toString() => message;
}

class OfflineQueuedException extends ApiException {
  const OfflineQueuedException()
    : super(
        0,
        'Saved securely on this device. It will sync when you are back online.',
        details: const {'queued': true},
      );
}

class ApiClient {
  ApiClient({http.Client? client, AuthStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? AuthStorage() {
    OfflineSyncManager.instance.registerFlushCallback(_flushQueuedChanges);
  }

  static const _defaultBaseUrl = 'https://heran.pythonanywhere.com/api/v1';
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );

  final http.Client _client;
  final AuthStorage _storage;

  Future<dynamic> get(String path, {bool authenticated = false}) async {
    final offline = OfflineSyncManager.instance;
    if (authenticated && offline.isOffline) {
      final cached = await offline.readCache(path);
      if (cached != null) {
        offline.markUsingCachedData(cached.cachedAt);
        return cached.data;
      }
    }
    try {
      return await _send('GET', path, authenticated: authenticated);
    } on ApiException catch (error) {
      if (error.statusCode != 0 || !authenticated) rethrow;
      final cached = await OfflineSyncManager.instance.readCache(path);
      if (cached == null) rethrow;
      OfflineSyncManager.instance.markUsingCachedData(cached.cachedAt);
      return cached.data;
    }
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) => _send('POST', path, body: body, authenticated: authenticated);

  Future<dynamic> put(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) => _send('PUT', path, body: body, authenticated: authenticated);

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) => _send('PATCH', path, body: body, authenticated: authenticated);

  Future<dynamic> delete(String path, {bool authenticated = false}) =>
      _send('DELETE', path, authenticated: authenticated);

  Future<dynamic> multipartPost(
    String path, {
    Map<String, String>? fields,
    http.MultipartFile? file,
    bool authenticated = false,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
    request.fields.addAll(fields ?? {});
    if (file != null) request.files.add(file);
    if (authenticated) {
      final accessToken = await _storage.accessToken;
      if (accessToken != null) {
        request.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    try {
      final streamed = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 30));
      OfflineSyncManager.instance.markNetworkAvailable();
      final result = _decodeResponse(response);
      await OfflineSyncManager.instance.markOnline();
      return result;
    } catch (error) {
      if (error is ApiException) rethrow;
      OfflineSyncManager.instance.markOffline();
      throw const ApiException(0, 'Unable to connect to the server.');
    }
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    required bool authenticated,
    bool replaying = false,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      final accessToken = await _storage.accessToken;
      if (accessToken != null) {
        headers['Authorization'] = 'Bearer $accessToken';
      }
    }

    final uri = Uri.parse('$baseUrl$path');
    late http.Response response;
    try {
      if (method == 'GET') {
        response = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 12));
      } else if (method == 'POST') {
        response = await _client
            .post(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 12));
      } else if (method == 'PUT') {
        response = await _client
            .put(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 12));
      } else if (method == 'PATCH') {
        response = await _client
            .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 12));
      } else if (method == 'DELETE') {
        response = await _client
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 12));
      } else {
        throw UnsupportedError('Unsupported HTTP method: $method');
      }
    } catch (error) {
      if (error is ApiException) rethrow;
      final offline = OfflineSyncManager.instance;
      offline.markOffline();
      if (!replaying &&
          authenticated &&
          OfflineSyncManager.canQueue(method, path)) {
        await offline.enqueue(method: method, path: path, body: body ?? {});
        throw const OfflineQueuedException();
      }
      throw const ApiException(0, 'Unable to connect to the server.');
    }

    OfflineSyncManager.instance.markNetworkAvailable();
    final result = _decodeResponse(response);
    await OfflineSyncManager.instance.markOnline();
    if (method == 'GET' && authenticated) {
      await OfflineSyncManager.instance.writeCache(path, result);
    }
    return result;
  }

  Future<void> _flushQueuedChanges() async {
    final offline = OfflineSyncManager.instance;
    final scope = await offline.currentScope();
    final queued = await offline.readQueue(scope: scope);
    if (queued.isEmpty) return;
    for (final item in queued) {
      try {
        await _send(
          item.method,
          item.path,
          body: item.body,
          authenticated: true,
          replaying: true,
        );
        await offline.removeQueueEntry(item.id, scope: scope);
      } on ApiException catch (error) {
        if (error.statusCode == 0) {
          offline.markOffline();
          return;
        }
        if (error.statusCode == 401) {
          offline.setSyncIssue(
            'Sign in again with this account to sync its pending changes.',
          );
          return;
        }
        await offline.removeQueueEntry(item.id, scope: scope);
        offline.setSyncIssue(
          'An offline change was rejected by the server. Review it and try again.',
        );
        return;
      } catch (_) {
        offline.setSyncIssue(
          'An offline change could not be applied. Review it and try again.',
        );
        return;
      }
    }
    offline.clearSyncIssue();
  }

  dynamic _decodeResponse(http.Response response) {
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = response.body;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        _messageFrom(decoded) ?? 'The request could not be completed.',
        details: decoded,
      );
    }
    return decoded;
  }

  String? _messageFrom(dynamic value) {
    if (value is String && value.isNotEmpty) return value;
    if (value is Map) {
      for (final key in const ['detail', 'message', 'msg', 'error']) {
        final message = value[key];
        if (message is String && message.isNotEmpty) return message;
        if (message is List && message.isNotEmpty) return message.join(', ');
      }
      return value.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n');
    }
    return null;
  }
}
