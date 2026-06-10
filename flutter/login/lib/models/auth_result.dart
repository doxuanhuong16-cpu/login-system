class AuthResult {
  const AuthResult._({
    required this.ok,
    required this.message,
    this.accountNotFound = false,
    this.token,
    this.email,
    this.fullName,
    this.avatarUrl,
  });

  factory AuthResult.success({
    required String token,
    required String email,
    required String message,
    String fullName = '',
    String avatarUrl = '',
  }) {
    return AuthResult._(
      ok: true,
      token: token,
      email: email,
      message: message,
      fullName: fullName,
      avatarUrl: avatarUrl,
    );
  }

  factory AuthResult.failure(String message, {bool accountNotFound = false}) {
    return AuthResult._(
      ok: false,
      message: message,
      accountNotFound: accountNotFound,
    );
  }

  final bool ok;
  final String message;
  final bool accountNotFound;
  final String? token;
  final String? email;
  final String? fullName;
  final String? avatarUrl;
}
