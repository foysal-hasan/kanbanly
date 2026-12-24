import 'package:shared_preferences/shared_preferences.dart';

/// Holds the bearer token sent with every request.
///
/// Preferences are not encrypted. Before shipping with a real backend, provide
/// an implementation backed by the Keychain and Keystore.
abstract interface class TokenStore {
  String? read();
  Future<void> write(String token);
  Future<void> clear();
}

class PreferencesTokenStore implements TokenStore {
  const PreferencesTokenStore(this._preferences, this._key);

  final SharedPreferences _preferences;
  final String _key;

  @override
  String? read() => _preferences.getString(_key);

  @override
  Future<void> write(String token) => _preferences.setString(_key, token);

  @override
  Future<void> clear() => _preferences.remove(_key);
}
