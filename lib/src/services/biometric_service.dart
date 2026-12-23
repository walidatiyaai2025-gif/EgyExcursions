import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BiometricService {
  static const _enabledKey = 'biometric_sign_in_enabled';
  static const _rememberKey = 'remember_me_enabled';
  static const _emailKey = 'saved_login_email';
  static const _passwordKey = 'saved_login_password';
  static final LocalAuthentication _auth = LocalAuthentication();
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static Future<bool> isAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      final enrolled = await _auth.getAvailableBiometrics();
      return supported && canCheck && enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, enabled);
  }

  static Future<bool> rememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberKey) ?? true;
  }

  static Future<void> setRememberMe(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, enabled);
  }

  // Never persist a token or a password in preferences if the keychain is unavailable.
  static String? _volatileToken;
  static bool get temporarySession => _volatileToken != null;

  static Future<bool> saveCredentials(String email, String password) async {
    if (temporarySession) return false;
    try {
      await _secureStorage.write(key: _emailKey, value: email);
      await _secureStorage.write(key: _passwordKey, value: password);
      return true;
    } catch (_) {
      await clearSavedCredentials();
      return false;
    }
  }

  static Future<Map<String, String>?> readCredentials() async {
    try {
      final email = await _secureStorage.read(key: _emailKey);
      final password = await _secureStorage.read(key: _passwordKey);
      if (email == null ||
          email.isEmpty ||
          password == null ||
          password.isEmpty) {
        return null;
      }
      return {'email': email, 'password': password};
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasSavedCredentials() async =>
      await readCredentials() != null;
  static Future<void> _delete(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {}
  }

  static Future<void> clearSavedCredentials() async {
    await _delete(_emailKey);
    await _delete(_passwordKey);
  }

  static Future<bool> hasActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    return temporarySession ||
        prefs.getBool('session_present') == true ||
        (prefs.getString('auth_token') ?? '').isNotEmpty;
  }

  static Future<String?> sessionToken() async {
    if (_volatileToken != null) return _volatileToken;
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString('auth_token');
    if (legacy != null && legacy.isNotEmpty) {
      await saveSession(legacy);
      return legacy;
    }
    if (prefs.getBool('session_present') != true) return null;
    try {
      final token = await _secureStorage.read(key: 'session_token');
      if (token != null && token.isNotEmpty) return token;
    } catch (_) {}
    await prefs.remove('session_present');
    await setEnabled(false);
    return null;
  }

  static Future<void> saveSession(String value) async {
    final prefs = await SharedPreferences.getInstance();
    _volatileToken = null;
    await prefs.remove('auth_token');
    await prefs.remove('session_present');
    try {
      await _secureStorage.write(key: 'session_token', value: value);
      await prefs.setBool('session_present', true);
    } catch (_) {
      _volatileToken = value;
      await setEnabled(false);
    }
  }

  static Future<void> clearSession() async {
    _volatileToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('session_present');
    await setEnabled(false);
    await _delete('session_token');
    await clearSavedCredentials();
  }

  static Future<bool> authenticate({
    String reason = 'Use your device biometrics to sign in to Egy Excursions',
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
