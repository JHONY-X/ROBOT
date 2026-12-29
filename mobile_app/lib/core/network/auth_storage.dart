import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';
  static const _accountKey = 'auth_account_identifier';
  static const FlutterSecureStorage _secure = FlutterSecureStorage();

  Future<String?> get accessToken => _readSecureWithMigration(_accessTokenKey);

  Future<String?> get refreshToken =>
      _readSecureWithMigration(_refreshTokenKey);

  Future<String?> get accountIdentifier async {
    final saved = (await _secure.read(key: _accountKey))?.trim().toLowerCase();
    if (saved != null && saved.isNotEmpty) return saved;
    final token = await accessToken;
    if (token == null) return null;
    try {
      final payload = token.split('.')[1];
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(payload))),
      );
      if (decoded is Map) {
        for (final key in const [
          'user_id',
          'userId',
          'sub',
          'email_address',
          'email',
        ]) {
          final value = decoded[key]?.toString().trim();
          if (value != null && value.isNotEmpty) {
            final identifier = 'user:$value'.toLowerCase();
            await _secure.write(key: _accountKey, value: identifier);
            return identifier;
          }
        }
      }
    } catch (_) {
      // Older tokens may not contain an account identifier claim.
    }
    final fallback = 'legacy-token:$token';
    await _secure.write(key: _accountKey, value: fallback);
    return fallback;
  }

  Future<void> saveTokens({
    required String access,
    required String refresh,
    String? accountIdentifier,
  }) async {
    await _secure.write(key: _accessTokenKey, value: access);
    await _secure.write(key: _refreshTokenKey, value: refresh);
    if (accountIdentifier != null && accountIdentifier.trim().isNotEmpty) {
      await _secure.write(
        key: _accountKey,
        value: accountIdentifier.trim().toLowerCase(),
      );
    }
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_accessTokenKey);
    await preferences.remove(_refreshTokenKey);
    await _secure.delete(key: _accessTokenKey);
    await _secure.delete(key: _refreshTokenKey);
    await _secure.delete(key: _accountKey);
  }

  Future<String?> _readSecureWithMigration(String key) async {
    final saved = await _secure.read(key: key);
    if (saved != null) return saved;
    final preferences = await SharedPreferences.getInstance();
    final legacy = preferences.getString(key);
    if (legacy == null) return null;
    await _secure.write(key: key, value: legacy);
    await preferences.remove(key);
    return legacy;
  }
}
