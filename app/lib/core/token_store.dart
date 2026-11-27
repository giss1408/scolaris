import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the refresh token lives between runs (the short access token only lives in memory). Phones use secure storage; a browser keeps it
/// for as long as the tab (see tab_token_store.dart).
abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String refresh);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  const SecureTokenStore();
  static const _key = 'refresh_token';
  static const _s = FlutterSecureStorage();
  @override
  Future<String?> read() => _s.read(key: _key);
  @override
  Future<void> write(String refresh) => _s.write(key: _key, value: refresh);
  @override
  Future<void> clear() => _s.delete(key: _key);
}

class MemoryTokenStore implements TokenStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String refresh) async => value = refresh;
  @override
  Future<void> clear() async => value = null;
}
