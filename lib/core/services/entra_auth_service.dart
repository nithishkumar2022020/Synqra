import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/models/scholar_models.dart';

class EntraAuthSession {
  final String accessToken;
  final String? idToken;
  final String? refreshToken;
  final DateTime? expiresAt;
  final String displayName;
  final String email;

  const EntraAuthSession({
    required this.accessToken,
    this.idToken,
    this.refreshToken,
    this.expiresAt,
    required this.displayName,
    required this.email,
  });

  bool get isExpired =>
      expiresAt != null &&
      DateTime.now().isAfter(expiresAt!.subtract(const Duration(seconds: 60)));

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    if (idToken != null) 'id_token': idToken,
    if (refreshToken != null) 'refresh_token': refreshToken,
    if (expiresAt != null) 'expires_at': expiresAt!.toIso8601String(),
    'display_name': displayName,
    'email': email,
  };

  factory EntraAuthSession.fromJson(Map<String, dynamic> json) {
    return EntraAuthSession(
      accessToken: (json['access_token'] ?? '').toString(),
      idToken: json['id_token']?.toString(),
      refreshToken: json['refresh_token']?.toString(),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
      displayName: (json['display_name'] ?? 'Microsoft Researcher').toString(),
      email: (json['email'] ?? '').toString(),
    );
  }
}

/// Microsoft Entra ID Authorization Code + PKCE helper for mobile (Android/iOS/macOS).
/// Uses the existing `flutter_appauth` and `flutter_secure_storage` dependencies.
class EntraAuthService {
  static const String defaultTenantId = '2f0550be-2612-465e-be20-3dcbfa2a8efd';
  static const String defaultClientId = String.fromEnvironment(
    'ENTRA_CLIENT_ID',
    defaultValue: 'e2881867-2e8c-4206-b450-37ec275dae0f',
  );
  static const String defaultApiAudience =
      'api://ed5c9f51-f747-4154-bbc4-8292f42a7c60';
  static const String defaultApiScope = '$defaultApiAudience/access_as_user';

  /// Custom redirect URI matching the unchanged Android package / applicationId
  /// `com.example.my_flutter_proj_dq` so USB reinstall updates in place.
  static const String androidPackageName = 'com.example.my_flutter_proj_dq';
  static const String redirectScheme = 'msauth.$androidPackageName';
  static const String redirectUri = '$redirectScheme://auth';

  static const String _kSessionKey = 'synqra_entra_pkce_session_v1';

  final FlutterAppAuth _appAuth;
  final FlutterSecureStorage _storage;

  EntraAuthService({FlutterAppAuth? appAuth, FlutterSecureStorage? storage})
    : _appAuth = appAuth ?? const FlutterAppAuth(),
      _storage = storage ?? const FlutterSecureStorage();

  static String discoveryUrlForTenant(String tenantId) {
    final clean = tenantId.trim().isEmpty ? defaultTenantId : tenantId.trim();
    return 'https://login.microsoftonline.com/$clean/v2.0/.well-known/openid-configuration';
  }

  static String scopeForAudience(String audience) {
    final clean =
        audience.trim().isEmpty
            ? defaultApiAudience
            : audience.trim().replaceAll(RegExp(r'/+$'), '');
    return clean.endsWith('/access_as_user') ? clean : '$clean/access_as_user';
  }

  Future<EntraAuthSession> signInWithPkce({
    PublicBackendConfig? publicConfig,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Microsoft Entra ID PKCE redirect is configured for mobile (redirect URI: $redirectUri). Use BYOK Guest Mode on web or sign in from Android/iOS.',
      );
    }

    final tenantId =
        publicConfig?.entraTenantId.isNotEmpty == true
            ? publicConfig!.entraTenantId
            : defaultTenantId;
    final envClientId = const String.fromEnvironment('ENTRA_CLIENT_ID');
    final clientId =
        envClientId.isNotEmpty
            ? envClientId
            : (publicConfig?.entraSpaClientId.isNotEmpty == true
                ? publicConfig!.entraSpaClientId
                : defaultClientId);
    final apiScope = scopeForAudience(
      publicConfig?.entraApiAudience ?? defaultApiAudience,
    );

    final result = await _appAuth.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        clientId,
        redirectUri,
        discoveryUrl: discoveryUrlForTenant(tenantId),
        scopes: <String>[
          'openid',
          'profile',
          'email',
          'offline_access',
          apiScope,
        ],
        promptValues: const <String>['select_account'],
      ),
    );

    final accessToken = result.accessToken ?? '';
    if (accessToken.isEmpty) {
      throw StateError('Entra ID did not return an access token.');
    }

    final claims = _decodeJwtClaims(result.idToken ?? accessToken);
    final email =
        (claims['email'] ??
                claims['preferred_username'] ??
                claims['upn'] ??
                'researcher@entra.local')
            .toString()
            .trim();
    final name = (claims['name'] ?? _nameFromEmail(email)).toString().trim();

    final session = EntraAuthSession(
      accessToken: accessToken,
      idToken: result.idToken,
      refreshToken: result.refreshToken,
      expiresAt: result.accessTokenExpirationDateTime,
      displayName: name.isEmpty ? 'Microsoft Researcher' : name,
      email: email,
    );
    await saveSession(session);
    return session;
  }

  Future<EntraAuthSession?> refreshSession({
    required EntraAuthSession existing,
    PublicBackendConfig? publicConfig,
  }) async {
    final refreshToken = existing.refreshToken;
    if (kIsWeb || refreshToken == null || refreshToken.isEmpty) return null;

    final tenantId =
        publicConfig?.entraTenantId.isNotEmpty == true
            ? publicConfig!.entraTenantId
            : defaultTenantId;
    final envClientId = const String.fromEnvironment('ENTRA_CLIENT_ID');
    final clientId =
        envClientId.isNotEmpty
            ? envClientId
            : (publicConfig?.entraSpaClientId.isNotEmpty == true
                ? publicConfig!.entraSpaClientId
                : defaultClientId);
    final apiScope = scopeForAudience(
      publicConfig?.entraApiAudience ?? defaultApiAudience,
    );

    final response = await _appAuth.token(
      TokenRequest(
        clientId,
        redirectUri,
        refreshToken: refreshToken,
        discoveryUrl: discoveryUrlForTenant(tenantId),
        scopes: <String>[
          'openid',
          'profile',
          'email',
          'offline_access',
          apiScope,
        ],
      ),
    );
    final accessToken = response.accessToken ?? '';
    if (accessToken.isEmpty) return null;

    final refreshed = EntraAuthSession(
      accessToken: accessToken,
      idToken: response.idToken ?? existing.idToken,
      refreshToken: response.refreshToken ?? refreshToken,
      expiresAt: response.accessTokenExpirationDateTime,
      displayName: existing.displayName,
      email: existing.email,
    );
    await saveSession(refreshed);
    return refreshed;
  }

  Future<void> saveSession(EntraAuthSession session) async {
    try {
      await _storage.write(
        key: _kSessionKey,
        value: jsonEncode(session.toJson()),
      );
    } catch (_) {}
  }

  Future<EntraAuthSession?> loadSession() async {
    try {
      final raw = await _storage.read(key: _kSessionKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return EntraAuthSession.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearSession() async {
    try {
      await _storage.delete(key: _kSessionKey);
    } catch (_) {}
  }

  Map<String, dynamic> _decodeJwtClaims(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return const {};
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded);
      return map is Map<String, dynamic> ? map : const {};
    } catch (_) {
      return const {};
    }
  }

  String _nameFromEmail(String email) {
    final local = email.split('@').first;
    final words =
        local
            .replaceAll(RegExp(r'[._\-]+'), ' ')
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
            .toList();
    return words.isEmpty ? 'Microsoft Researcher' : words.join(' ');
  }
}
