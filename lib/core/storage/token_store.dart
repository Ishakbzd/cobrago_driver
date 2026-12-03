import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The only place the Sanctum token touches storage.
///
/// `ARCHITECTURE.md` section 6: the token lives in secure storage only, never
/// in preferences, the domain, a log line or the local database. The pending
/// revoke key holds one token left behind by an offline sign-out (O-4).
class TokenStore {
  TokenStore(this._storage);

  static const String tokenKey = 'auth_token';
  static const String pendingRevokeKey = 'auth_pending_revoke_token';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: tokenKey);

  Future<void> writeToken(String token) {
    return _storage.write(key: tokenKey, value: token);
  }

  Future<void> clearToken() => _storage.delete(key: tokenKey);

  Future<String?> readPendingRevokeToken() {
    return _storage.read(key: pendingRevokeKey);
  }

  Future<void> writePendingRevokeToken(String token) {
    return _storage.write(key: pendingRevokeKey, value: token);
  }

  Future<void> clearPendingRevokeToken() {
    return _storage.delete(key: pendingRevokeKey);
  }
}
