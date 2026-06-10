import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../widgets/auth_content.dart';
import '../widgets/auth_shell.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/primary_auth_button.dart';
import '../widgets/snackbar.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    _email.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (_showError) {
      final email = _email.text.trim();
      final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
      if (isValid) {
        setState(() => _showError = false);
      } else {
        setState(() {});
      }
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _email.removeListener(_onTextChanged);
    _email.dispose();
    super.dispose();
  }

  void _send() {
    final email = _email.text.trim();
    final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    setState(() => _showError = !isValid);

    if (isValid) {
      showMessage(
        context,
        'Forgot password API is not implemented in the backend yet.',
      );
    }
  }

  IconData? get _suffixIcon {
    if (_showError) {
      return Icons.close;
    }
    final email = _email.text.trim();
    if (email.isNotEmpty && RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return Icons.check;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Forgot password',
      child: AuthContent(
        topSpacing: 96,
        form: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Please, enter your email address. You will receive\n'
              'a link to create a new password via email.',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13,
                height: 1.28,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 22),
            AuthTextField(
              controller: _email,
              label: 'Email',
              hintText: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _send(),
              errorText: _showError
                  ? 'Not a valid email address. Should be your@email.com'
                  : null,
              suffixIcon: _suffixIcon,
            ),
            const SizedBox(height: 52),
            PrimaryAuthButton(label: 'SEND', onPressed: _send),
          ],
        ),
      ),
    );
  }
}
