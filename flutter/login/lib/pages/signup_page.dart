import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_api.dart';
import '../services/session_registration.dart';
import '../services/token_store.dart';
import '../widgets/auth_content.dart';
import '../widgets/auth_footer.dart';
import '../widgets/auth_link.dart';
import '../widgets/auth_shell.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/primary_auth_button.dart';
import '../widgets/snackbar.dart';
import 'login_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({this.redirectUri, this.initialEmail = '', super.key});

  final Uri? redirectUri;
  final String initialEmail;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _api = AuthApi();
  bool _loading = false;
  bool _signUpSubmitted = false;
  String? _backendEmailError;

  @override
  void initState() {
    super.initState();
    _name.addListener(_onTextChanged);
    _email.addListener(_onTextChanged);
    _password.addListener(_onTextChanged);
    if (widget.initialEmail.isNotEmpty) {
      _email.text = widget.initialEmail;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleRedirect());
  }

  void _onTextChanged() {
    if (_backendEmailError != null) {
      _backendEmailError = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _name.removeListener(_onTextChanged);
    _email.removeListener(_onTextChanged);
    _password.removeListener(_onTextChanged);
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validateName(String value) {
    return value.trim().isNotEmpty;
  }

  bool _validateEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
  }

  bool _validatePassword(String value) {
    return value.length >= 6;
  }

  String? get _nameErrorText {
    if (!_signUpSubmitted) return null;
    if (!_validateName(_name.text)) {
      return 'Name cannot be empty';
    }
    return null;
  }

  String? get _emailErrorText {
    if (_backendEmailError != null) return _backendEmailError;
    if (!_signUpSubmitted && _email.text.isEmpty) return null;
    if (_email.text.isNotEmpty && !_validateEmail(_email.text)) {
      return 'Not a valid email address. Should be your@email.com';
    }
    if (_signUpSubmitted && _email.text.isEmpty) {
      return 'Email cannot be empty';
    }
    return null;
  }

  String? get _passwordErrorText {
    if (!_signUpSubmitted && _password.text.isEmpty) return null;
    if (_password.text.isNotEmpty && !_validatePassword(_password.text)) {
      return 'Password must be at least 6 characters';
    }
    if (_signUpSubmitted && _password.text.isEmpty) {
      return 'Password cannot be empty';
    }
    return null;
  }

  IconData? _getSuffixIcon(String text, bool Function(String) validator, String? errorText) {
    if (errorText != null) {
      return Icons.close;
    }
    if (text.isNotEmpty && validator(text)) {
      return Icons.check;
    }
    return null;
  }

  Future<void> _register() async {
    setState(() => _signUpSubmitted = true);

    final nameValid = _validateName(_name.text);
    final emailValid = _validateEmail(_email.text);
    final passValid = _validatePassword(_password.text);

    if (!nameValid || !emailValid || !passValid) {
      return;
    }

    setState(() => _loading = true);
    final result = await _api.register(
      fullName: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginPage(
            redirectUri: Uri(
              path: '/login',
              queryParameters: {
                'signup': 'success',
                'email': result.email ?? _email.text.trim(),
              },
            ),
          ),
        ),
        (route) => false,
      );
    } else {
      final msg = result.message.toLowerCase();
      if (msg.contains('email da ton tai') ||
          msg.contains('email already exists') ||
          msg.contains('email đã tồn tại')) {
        setState(() {
          _backendEmailError = 'Email already exists in the system';
        });
      } else {
        showMessage(context, result.message);
      }
    }
  }

  Future<void> _openOAuth(String provider) async {
    final uri = Uri.parse(
      '${AuthApi.baseUrl}/api/auth/oauth2/signup/$provider',
    );
    await TokenStore.markOAuthSignupPending();
    SessionRegistration.beginExternalAuth();
    final opened = await launchUrl(
      uri,
      webOnlyWindowName: '_self',
    );
    if (!opened && mounted) {
      SessionRegistration.cancelExternalAuth();
      await TokenStore.clearOAuthSignupPending();
      if (!mounted) return;
      showMessage(context, 'Cannot open $provider login.');
    }
  }

  void _handleRedirect() {
    if (!mounted) return;
    final uri = widget.redirectUri;
    if (uri == null) return;

    if (uri.queryParameters['reason'] == 'account_not_found') {
      showMessage(context, 'Tai khoan chua dang ky. Vui long dang ky.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Sign up',
      child: AuthContent(
        topSpacing: 62,
        form: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _name,
              label: 'Name',
              hintText: 'Name',
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              errorText: _nameErrorText,
              suffixIcon: _getSuffixIcon(_name.text, _validateName, _nameErrorText),
            ),
            const SizedBox(height: 8),
            AuthTextField(
              controller: _email,
              label: 'Email',
              hintText: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              errorText: _emailErrorText,
              suffixIcon: _getSuffixIcon(_email.text, _validateEmail, _emailErrorText),
            ),
            const SizedBox(height: 8),
            AuthTextField(
              controller: _password,
              label: 'Password',
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _register(),
              errorText: _passwordErrorText,
              suffixIcon: _getSuffixIcon(_password.text, _validatePassword, _passwordErrorText),
            ),
            const SizedBox(height: 10),
            AuthLink(
              text: 'Already have an account?',
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryAuthButton(
              label: 'SIGN UP',
              loading: _loading,
              onPressed: _register,
            ),
          ],
        ),
        footer: AuthFooter(
          caption: 'Or sign up with social account',
          onGoogle: () => _openOAuth('google'),
          onFacebook: () => _openOAuth('facebook'),
        ),
      ),
    );
  }
}
