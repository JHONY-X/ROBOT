import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_storage.dart';

class OfflineCacheEntry {
  const OfflineCacheEntry(this.data, this.cachedAt);
  final dynamic data;
  final DateTime cachedAt;
}

class OfflineQueueEntry {
  const OfflineQueueEntry({
    required this.id,
    required this.scope,
    required this.method,
    required this.path,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String scope;
  final String method;
  final String path;
  final Map<String, dynamic> body;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'scope': scope,
    'method': method,
    'path': path,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
  };

  factory OfflineQueueEntry.fromJson(Map<String, dynamic> json) =>
      OfflineQueueEntry(
        id: json['id'] as String,
        scope: json['scope'] as String,
        method: json['method'] as String,
        path: json['path'] as String,
        body: Map<String, dynamic>.from(json['body'] as Map),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Encrypted, account-scoped cache and retry queue for mobile offline use.
class OfflineSyncManager extends ChangeNotifier {
  OfflineSyncManager._() {
    _initializeConnectivity();
  }

  static final OfflineSyncManager instance = OfflineSyncManager._();
  static const FlutterSecureStorage _secure = FlutterSecureStorage();
  static const String _cachePrefix = 'rohobot_offline_cache_';
  static const String _queuePrefix = 'rohobot_offline_queue_';

  bool isOffline = false;
  int pendingCount = 0;
  DateTime? lastOnlineSync;
  DateTime? lastCacheReadAt;
  String? syncIssue;
  bool _syncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Future<void> Function()? _flushCallback;

  Future<void> _initializeConnectivity() async {
    try {
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
        results,
      ) {
        final connected = results.any(
          (result) => result != ConnectivityResult.none,
        );
        if (connected) {
          isOffline = false;
          notifyListeners();
          unawaited(syncPending());
        } else {
          markOffline();
        }
      }, onError: (_) => markOffline());
      final current = await Connectivity().checkConnectivity();
      isOffline = !current.any((result) => result != ConnectivityResult.none);
      await refreshPendingCount();
      notifyListeners();
    } catch (_) {
      // HTTP request outcomes remain the source of truth if the platform
      // connectivity plugin is unavailable.
    }
  }

  void registerFlushCallback(Future<void> Function() callback) {
    _flushCallback = callback;
  }

  Future<String> currentScope() async {
    final account = await AuthStorage().accountIdentifier;
    final scope = _hash(account ?? 'anonymous-session');
    return scope;
  }

  Future<OfflineCacheEntry?> readCache(String path) async {
    try {
      final scope = await currentScope();
      final raw = await _secure.read(key: '$_cachePrefix$scope${_hash(path)}');
      if (raw == null) return null;
      final value = jsonDecode(raw);
      if (value is! Map) return null;
      return OfflineCacheEntry(
        value['data'],
        DateTime.parse(value['cachedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> writeCache(String path, dynamic data) async {
    try {
      final encoded = jsonEncode({
        'data': data,
        'cachedAt': DateTime.now().toIso8601String(),
      });
      // Keychain and Android Keystore-backed preferences have practical value
      // size limits; skip unusually large collection responses.
      if (utf8.encode(encoded).length > 1500 * 1024) return;
      final scope = await currentScope();
      await _secure.write(
        key: '$_cachePrefix$scope${_hash(path)}',
        value: encoded,
      );
    } catch (_) {
      // A cache write must never turn a successful server response into error.
    }
  }

  Future<List<OfflineQueueEntry>> readQueue({String? scope}) async {
    try {
      final activeScope = scope ?? await currentScope();
      final raw = await _secure.read(key: '$_queuePrefix$activeScope');
      if (raw == null) return const [];
      final value = jsonDecode(raw);
      if (value is! List) return const [];
      return value
          .whereType<Map>()
          .map(
            (item) =>
                OfflineQueueEntry.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((item) => item.scope == activeScope)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> enqueue({
    required String method,
    required String path,
    required Map<String, dynamic> body,
  }) async {
    final scope = await currentScope();
    final entries = await readQueue(scope: scope);
    final sameRequestIndex = entries.indexWhere(
      (entry) => entry.method == method && entry.path == path,
    );
    final entry = OfflineQueueEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      scope: scope,
      method: method,
      path: path,
      body: Map<String, dynamic>.from(body),
      createdAt: DateTime.now(),
    );
    if (sameRequestIndex >= 0) {
      final existing = entries[sameRequestIndex];
      entries[sameRequestIndex] = OfflineQueueEntry(
        id: entry.id,
        scope: scope,
        method: method,
        path: path,
        body: method == 'PATCH' ? {...existing.body, ...body} : body,
        createdAt: existing.createdAt,
      );
    } else {
      entries.add(entry);
    }
    await _writeQueue(scope, entries);
    await _applyOptimisticUpdate(method, path, body);
    isOffline = true;
    syncIssue = null;
    await refreshPendingCount();
    notifyListeners();
  }

  Future<void> _applyOptimisticUpdate(
    String method,
    String path,
    Map<String, dynamic> body,
  ) async {
    if (method != 'PATCH' && method != 'PUT') return;
    if (path != '/professionals/profile/me/' &&
        path != '/organizations/organization/me/') {
      return;
    }
    final cached = await readCache(path);
    if (cached?.data is! Map) return;
    final current = Map<String, dynamic>.from(cached!.data as Map);
    final updated = method == 'PATCH' ? {...current, ...body} : body;
    await writeCache(path, updated);
  }

  Future<void> removeQueueEntry(String id, {String? scope}) async {
    final activeScope = scope ?? await currentScope();
    final entries = await readQueue(scope: activeScope);
    entries.removeWhere((entry) => entry.id == id);
    await _writeQueue(activeScope, entries);
    await refreshPendingCount();
    notifyListeners();
  }

  Future<void> _writeQueue(
    String scope,
    List<OfflineQueueEntry> entries,
  ) async {
    final key = '$_queuePrefix$scope';
    if (entries.isEmpty) {
      await _secure.delete(key: key);
      return;
    }
    await _secure.write(
      key: key,
      value: jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }

  Future<void> refreshPendingCount() async {
    pendingCount = (await readQueue()).length;
    notifyListeners();
  }

  void markOffline() {
    if (isOffline) return;
    isOffline = true;
    notifyListeners();
  }

  void markNetworkAvailable() {
    if (!isOffline) return;
    isOffline = false;
    notifyListeners();
  }

  void markUsingCachedData(DateTime cachedAt) {
    isOffline = true;
    lastCacheReadAt = cachedAt;
    notifyListeners();
  }

  void setSyncIssue(String message) {
    syncIssue = message;
    notifyListeners();
  }

  void clearSyncIssue() {
    if (syncIssue == null) return;
    syncIssue = null;
    notifyListeners();
  }

  Future<void> markOnline() async {
    isOffline = false;
    lastOnlineSync = DateTime.now();
    await refreshPendingCount();
    notifyListeners();
    unawaited(syncPending());
  }

  Future<void> syncPending() async {
    if (_syncing || isOffline) return;
    final callback = _flushCallback;
    if (callback == null) return;
    _syncing = true;
    try {
      await callback();
    } finally {
      _syncing = false;
      await refreshPendingCount();
    }
  }

  Future<void> onAppResumed() async {
    try {
      final current = await Connectivity().checkConnectivity();
      final connected = current.any(
        (result) => result != ConnectivityResult.none,
      );
      isOffline = !connected;
      notifyListeners();
      if (connected) await syncPending();
    } catch (_) {
      await syncPending();
    }
  }

  Future<void> clearAccountCache(String? accountIdentifier) async {
    if (accountIdentifier == null) return;
    final scope = _hash(accountIdentifier);
    try {
      final all = await _secure.readAll();
      for (final key in all.keys.where(
        (key) => key.startsWith('$_cachePrefix$scope'),
      )) {
        await _secure.delete(key: key);
      }
    } catch (_) {
      // Ignore cleanup errors; tokens are still removed by AuthStorage.
    }
  }

  static bool canQueue(String method, String path) {
    if (method != 'PATCH' && method != 'PUT') return false;
    if (path.contains('?') || path.contains('#')) return false;
    final normalized = path.split('?').first;
    if (const {
      '/professionals/profile/me/',
      '/organizations/organization/me/',
      '/invite/control/',
      '/notifications/mark-all-read/',
    }.contains(normalized)) {
      return true;
    }
    final patterns = <RegExp>[
      RegExp(r'^/notifications/\d+/mark-read/$'),
      RegExp(r'^/professionals/(qualifications|skills|experiences)/\d+/$'),
      RegExp(r'^/subscriptions/admin/payment-accounts/\d+/$'),
    ];
    return patterns.any((pattern) => pattern.hasMatch(normalized));
  }

  static String _hash(String value) {
    // Stable dual 32-bit hashes keep PII and paths out of storage keys while
    // making accidental cross-account key collisions extremely unlikely.
    var first = 0x811c9dc5;
    var second = 0x9e3779b9;
    for (final byte in utf8.encode(value)) {
      first = ((first ^ byte) * 0x01000193) & 0xffffffff;
      second = ((second ^ byte) * 0x85ebca6b) & 0xffffffff;
    }
    return '${first.toRadixString(16).padLeft(8, '0')}${second.toRadixString(16).padLeft(8, '0')}';
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
