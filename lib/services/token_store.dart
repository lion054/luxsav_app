import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the traveller's sign-in token is kept: the phone's secure storage
/// (the Android keystore), not with the ordinary settings. Tests swap in
/// [MemoryTokenStore].
abstract class TokenStore {
  static TokenStore current = SecureTokenStore();

  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  static const _key = 'luxsav_customer_token_v1';
  final _storage = const FlutterSecureStorage();

  // The secure store can fail (a restored backup that can't be decrypted, a
  // locked keystore). A token that can't be read is the same as no token: the
  // traveller signs in again.
  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

class MemoryTokenStore implements TokenStore {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}
