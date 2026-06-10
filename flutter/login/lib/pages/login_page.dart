import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_api.dart';
import '../services/session_registration.dart';
import '../services/token_store.dart';
import '../widgets/auth_content.dart';
import '../widgets/auth_footer.dart';
import '../widgets/auth_link.dart';
import '../widgets/auth_prompt_link.dart';
import '../widgets/auth_shell.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/primary_auth_button.dart';
import '../widgets/snackbar.dart';
import 'forgot_password_page.dart';
import 'main_page.dart';
import 'signup_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({this.redirectUri, super.key});

  final Uri? redirectUri;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _api = AuthApi();
  bool _loading = false;
  bool _loginSubmitted = false;
  String? _backendEmailError;
  String? _backendPasswordError;

  @override
  void initState() {
    super.initState();
    _email.addListener(_onTextChanged);
    _password.addListener(_onTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleRedirect());
  }

  void _onTextChanged() {
    if (_backendEmailError != null || _backendPasswordError != null) {
      _backendEmailError = null;
      _backendPasswordError = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _email.removeListener(_onTextChanged);
    _password.removeListener(_onTextChanged);
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validateEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
  }

  bool _validatePassword(String value) {
    return value.isNotEmpty;
  }

  String? get _emailErrorText {
    if (_backendEmailError != null) return _backendEmailError;
    if (!_loginSubmitted && _email.text.isEmpty) return null;
    if (_email.text.isNotEmpty && !_validateEmail(_email.text)) {
      return 'Not a valid email address. Should be your@email.com';
    }
    if (_loginSubmitted && _email.text.isEmpty) {
      return 'Email cannot be empty';
    }
    return null;
  }

  String? get _passwordErrorText {
    if (_backendPasswordError != null) return _backendPasswordError;
    if (!_loginSubmitted) return null;
    if (_password.text.isEmpty) {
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

  Future<void> _login() async {
    setState(() => _loginSubmitted = true);

    final emailValid = _validateEmail(_email.text);
    final passValid = _validatePassword(_password.text);

    if (!emailValid || !passValid) {
      return;
    }

    final email = _email.text.trim();

    setState(() => _loading = true);
    final result = await _api.login(email: email, password: _password.text);
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      await TokenStore.save(result);
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const MainPage()));
    } else {
      final msg = result.message.toLowerCase();
      if (msg.contains('email khong ton tai') ||
          msg.contains('email không tồn tại') ||
          msg.contains('khong ton tai') ||
          result.accountNotFound) {
        setState(() {
          _backendEmailError = 'Tài khoản không tồn tại. Vui lòng đăng ký.';
        });
      } else if (msg.contains('mat khau khong dung') ||
                 msg.contains('mật khẩu không đúng') ||
                 msg.contains('password') ||
                 msg.contains('credentials')) {
        setState(() {
          _backendPasswordError = 'Mật khẩu không đúng. Vui lòng kiểm tra lại.';
        });
      } else {
        showMessage(context, result.message);
      }
    }
  }

  Future<void> _openOAuth(String provider) async {
    final uri = Uri.parse('${AuthApi.baseUrl}/oauth2/authorization/$provider');
    SessionRegistration.beginExternalAuth();
    final opened = await launchUrl(
      uri,
      webOnlyWindowName: '_self',
    );
    if (!opened && mounted) {
      SessionRegistration.cancelExternalAuth();
      showMessage(context, 'Cannot open $provider login.');
    }
  }

  Future<void> _handleRedirect() async {
    if (!mounted) return;
    final uri = widget.redirectUri;
    if (uri == null) return;

    final email = uri.queryParameters['email'] ?? '';
    if (uri.queryParameters['signup'] == 'success') {
      showMessage(context, 'Dang ky thanh cong. Vui long dang nhap.');
      return;
    }

    if (uri.queryParameters['oauthSignup'] == 'success') {
      SessionRegistration.completeExternalAuth();
      await TokenStore.clearOAuthSignupPending();
      if (!mounted) return;
      await SessionRegistration.registerEmail(email);
      if (!mounted) return;
      showMessage(context, 'Dang ky thanh cong. Vui long dang nhap.');
      return;
    }

    if (uri.queryParameters['oauthLogin'] == 'account_not_found' ||
        uri.queryParameters['reason'] == 'account_not_found') {
      SessionRegistration.completeExternalAuth();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SignUpPage(
            redirectUri: Uri(
              path: '/signup',
              queryParameters: {'reason': 'account_not_found'},
            ),
            initialEmail: email,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Login',
      child: AuthContent(
        topSpacing: 62,
        form: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _login(),
              errorText: _passwordErrorText,
              suffixIcon: _getSuffixIcon(_password.text, _validatePassword, _passwordErrorText),
            ),
            const SizedBox(height: 10),
            AuthLink(
              text: 'Forgot your password?',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
              ),
            ),
            const SizedBox(height: 16),
            PrimaryAuthButton(
              label: 'LOGIN',
              loading: _loading,
              onPressed: _login,
            ),
            const SizedBox(height: 8),
            AuthPromptLink(
              text: "Don't have an account?",
              actionText: 'Sign up',
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SignUpPage())),
            ),
          ],
        ),
        footer: AuthFooter(
          caption: 'Or login with social account',
          onGoogle: () => _openOAuth('google'),
          onFacebook: () => _openOAuth('facebook'),
        ),
      ),
    );
  }
}
