import 'dart:convert';

import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';
import '../../core/network/offline_sync_manager.dart';

class AuthSession {
  const AuthSession({
    required this.access,
    required this.refresh,
    required this.role,
    this.user,
  });

  final String access;
  final String refresh;
  final String role;
  final Map<String, dynamic>? user;
}

class AuthApiService {
  AuthApiService({ApiClient? client, AuthStorage? storage})
    : _client = client ?? ApiClient(storage: storage),
      _storage = storage ?? AuthStorage();

  final ApiClient _client;
  final AuthStorage _storage;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      '/user/login/',
      body: {'email_address': email, 'password': password},
    );
    final data = _map(response);
    final access = _requiredString(data, 'access');
    final refresh = _requiredString(data, 'refresh');
    final role = _roleFromAccessToken(access);
    await _storage.saveTokens(
      access: access,
      refresh: refresh,
      accountIdentifier: email,
    );
    await OfflineSyncManager.instance.refreshPendingCount();
    return AuthSession(
      access: access,
      refresh: refresh,
      role: role,
      user: data,
    );
  }

  Future<String?> restoreRole() async {
    final access = await _storage.accessToken;
    if (access == null) return null;
    try {
      final claims = _tokenClaims(access);
      final role = _roleFromAccessToken(access);
      final expiry = claims['exp'];
      if (expiry is! num ||
          DateTime.fromMillisecondsSinceEpoch(expiry.toInt() * 1000)
              .isAfter(DateTime.now())) {
        return role;
      }
      try {
        return (await refresh()).role;
      } on ApiException catch (error) {
        // An expired access token cannot be refreshed offline, but the signed-in
        // account can still open its account-scoped cached data. Online API
        // calls continue to require a valid server session.
        if (error.statusCode == 0) return role;
        return null;
      }
    } on ApiException {
      return null;
    }
  }

  Future<dynamic> register({
    required String firstName,
    required String middleName,
    required String lastName,
    required String emailAddress,
    required String phoneNumber,
    required String password,
    required String password2,
    String? invitationLink,
  }) => _client.post(
    '/user/register/',
    body: {
      'first_name': firstName,
      'middle_name': middleName,
      'last_name': lastName,
      'email_address': emailAddress,
      'phone_number': phoneNumber,
      'password': password,
      'password2': password2,
      if (invitationLink != null && invitationLink.isNotEmpty)
        'invitation_link': invitationLink,
    },
  );

  Future<void> logout() async {
    final refresh = await _storage.refreshToken;
    final account = await _storage.accountIdentifier;
    try {
      if (refresh != null) {
        await _client.post(
          '/user/logout/',
          authenticated: true,
          body: {'refresh_token': refresh},
        );
      }
    } finally {
      await OfflineSyncManager.instance.clearAccountCache(account);
      await _storage.clear();
    }
  }

  Future<AuthSession> refresh() async {
    final refresh = await _storage.refreshToken;
    if (refresh == null) {
      throw const ApiException(401, 'Your session has expired.');
    }
    final data = _map(
      await _client.post('/user/refresh/', body: {'refresh': refresh}),
    );
    final access = _requiredString(data, 'access');
    final role = _roleFromAccessToken(access);
    await _storage.saveTokens(
      access: access,
      refresh: data['refresh'] as String? ?? refresh,
    );
    return AuthSession(
      access: access,
      refresh: data['refresh'] as String? ?? refresh,
      role: role,
      user: data,
    );
  }

  Future<dynamic> changeProfile({
    required String firstName,
    String middleName = '',
    required String lastName,
    required String phoneNumber,
  }) => _client.put(
    '/user/change-profile/',
    authenticated: true,
    body: {
      'first_name': firstName,
      'middle_name': middleName,
      'last_name': lastName,
      'phone_number': phoneNumber,
    },
  );

  Future<dynamic> changePassword({
    required String currentPassword,
    required String password,
    required String password2,
  }) => _client.patch(
    '/user/change-password/',
    authenticated: true,
    body: {
      'current_password': currentPassword,
      'password_1': password,
      'password_2': password2,
    },
  );

  Future<dynamic> requestPasswordReset(String emailAddress) => _client.post(
    '/user/forget-password/',
    body: {'email_address': emailAddress},
  );

  Future<dynamic> resetPassword({
    required String uidb64,
    required String token,
    required String password,
    required String password2,
  }) => _client.put(
    '/user/reset-password/',
    body: {
      'uidb64': uidb64,
      'token': token,
      'password_1': password,
      'password_2': password2,
    },
  );

  Future<Map<String, dynamic>> confirmPasswordReset({
    required String uidb64,
    required String token,
  }) async =>
      _map(await _client.get('/user/reset-password-confirm/$uidb64/$token/'));

  Future<dynamic> verifyEmail({required String code, required String phone}) =>
      _client.post('/user/verify-email/', body: {'code': code, 'phone': phone});

  Future<dynamic> resendOtp(String emailAddress) =>
      _client.post('/user/resend-otp/', body: {'email_address': emailAddress});

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  String _requiredString(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is String && value.isNotEmpty) return value;
    throw const ApiException(
      500,
      'The server returned an invalid authentication response.',
    );
  }

  String _roleFromAccessToken(String token) {
    try {
      final claims = _tokenClaims(token);
      final role = claims['role'];
      if (role == 'Professionals') return 'candidate';
      if (role == 'Organizations') return 'employer';
      if (role == 'staff') return 'admin';
    } catch (_) {
      // The server token is the role authority; an unreadable token must not
      // silently send an account to the candidate workspace.
    }
    throw const ApiException(
      500,
      'The server returned an invalid account role.',
    );
  }

  Map<String, dynamic> _tokenClaims(String token) {
    final segments = token.split('.');
    if (segments.length != 3) throw const FormatException();
    final normalized = base64Url.normalize(segments[1]);
    final claims = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    if (claims is! Map) throw const FormatException();
    return Map<String, dynamic>.from(claims);
  }
}
