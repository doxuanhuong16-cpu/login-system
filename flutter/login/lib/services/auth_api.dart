import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auth_result.dart';

class AuthApi {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _lanBaseUrl = 'https://urethane-small-gown.ngrok-free.dev';

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty &&
        !_configuredBaseUrl.contains('localhost')) {
      return _configuredBaseUrl;
    }
    // Dùng chung địa chỉ IP mạng nội bộ cho tất cả nền tảng
    // (Web, Android, iOS) để sửa lỗi localhost trên điện thoại.
    return _lanBaseUrl;
  }

  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _post('/api/auth/register', {
      'fullName': fullName,
      'email': email,
      'password': password,
    }, requireToken: false);
  }

  Future<AuthResult> login({required String email, required String password}) {
    return _post('/api/auth/login', {
      'email': email,
      'password': password,
    }, requireToken: true);
  }

  Future<AuthResult> _post(
    String path,
    Map<String, String> body, {
    required bool requireToken,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    late final http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'ngrok-skip-browser-warning': 'true',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 12));
    } catch (error) {
      return AuthResult.failure('Network error calling $baseUrl$path: $error');
    }

    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (error) {
      if (path == '/api/auth/login' && response.statusCode == 404) {
        return AuthResult.failure(
          'Tai khoan khong ton tai. Vui long dang ky.',
          accountNotFound: true,
        );
      }
      final preview = response.body.length > 160
          ? response.body.substring(0, 160)
          : response.body;
      return AuthResult.failure(
        'Server returned invalid response (${response.statusCode}): $preview',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final token = data['token'] as String?;
      if (requireToken && (token == null || token.isEmpty)) {
        return AuthResult.failure('Login succeeded but token is missing.');
      }
      return AuthResult.success(
        token: token ?? '',
        email: data['email'] as String? ?? body['email'] ?? '',
        message: data['message'] as String? ?? 'Success',
        fullName:
            data['fullName'] as String? ??
            data['name'] as String? ??
            data['username'] as String? ??
            '',
        avatarUrl:
            data['avatarUrl'] as String? ??
            data['imageUrl'] as String? ??
            data['photoUrl'] as String? ??
            '',
      );
    }

    if (path == '/api/auth/login' && response.statusCode == 404) {
      return AuthResult.failure(
        'Tai khoan khong ton tai. Vui long dang ky.',
        accountNotFound: true,
      );
    }

    return AuthResult.failure(
      data['message'] as String? ??
          data['error'] as String? ??
          'Request failed.',
    );
  }
}
