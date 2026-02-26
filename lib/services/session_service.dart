import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  SessionService._();
  static final instance = SessionService._();

  static const _keyIsLoggedIn = 'is_logged_in';
  static const _keyUserId = 'session_user_id';
  static const _keyAuthMethod = 'session_auth_method';
  static const _keySignedInAt = 'session_signed_in_at';

  Future<void> saveSession({
    required User user,
    required String authMethod,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserId, user.uid);
    await prefs.setString(_keyAuthMethod, authMethod);
    await prefs.setString(_keySignedInAt, DateTime.now().toIso8601String());
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyAuthMethod);
    await prefs.remove(_keySignedInAt);
  }

  Future<bool> hasSavedLoginState() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    final sessionUid = prefs.getString(_keyUserId);
    return isLoggedIn && (sessionUid?.isNotEmpty ?? false);
  }

  Future<bool> isSessionValidFor(User? user) async {
    if (user == null) return false;

    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    final sessionUid = prefs.getString(_keyUserId);
    return isLoggedIn && sessionUid == user.uid;
  }
}
