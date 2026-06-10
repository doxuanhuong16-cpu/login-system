import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_result.dart';

class TokenStore {
  const TokenStore._();

  static const _tokenKey = 'auth_token';
  static const _emailKey = 'auth_email';
  static const _fullNameKey = 'auth_full_name';
  static const _avatarUrlKey = 'auth_avatar_url';
  static const _oauthSignupPendingKey = 'oauth_signup_pending';

  static Future<void> save(AuthResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, result.token ?? '');
    await prefs.setString(_emailKey, result.email ?? '');
    await prefs.setString(_fullNameKey, result.fullName ?? '');
    await prefs.setString(_avatarUrlKey, result.avatarUrl ?? '');
  }

  static Future<void> saveToken({
    required String token,
    String email = '',
    String fullName = '',
    String avatarUrl = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_emailKey, email);
    await prefs.setString(_fullNameKey, fullName);
    await prefs.setString(_avatarUrlKey, avatarUrl);
  }

  static Future<void> markOAuthSignupPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_oauthSignupPendingKey, true);
  }

  static Future<bool> takeOAuthSignupPending() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getBool(_oauthSignupPendingKey) ?? false;
    if (pending) {
      await prefs.remove(_oauthSignupPendingKey);
    }
    return pending;
  }

  static Future<void> clearOAuthSignupPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_oauthSignupPendingKey);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    return (token != null && token.isNotEmpty) ? token : null;
  }

  static Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  static Future<String?> getFullName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_fullNameKey);
  }

  static Future<String?> getAvatarUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_avatarUrlKey);
  }

  static Future<void> saveProfile({
    String fullName = '',
    String email = '',
    String avatarUrl = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (fullName.isNotEmpty) {
      await prefs.setString(_fullNameKey, fullName);
    }
    if (email.isNotEmpty) {
      await prefs.setString(_emailKey, email);
    }
    if (avatarUrl.isNotEmpty) {
      await prefs.setString(_avatarUrlKey, avatarUrl);
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_fullNameKey);
    await prefs.remove(_avatarUrlKey);
  }
}
