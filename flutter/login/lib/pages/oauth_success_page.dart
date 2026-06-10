import 'package:flutter/material.dart';

import '../services/token_store.dart';
import 'login_page.dart';
import 'main_page.dart';

class OAuthSuccessPage extends StatefulWidget {
  const OAuthSuccessPage({required this.uri, super.key});

  final Uri uri;

  @override
  State<OAuthSuccessPage> createState() => _OAuthSuccessPageState();
}

class _OAuthSuccessPageState extends State<OAuthSuccessPage> {
  @override
  void initState() {
    super.initState();
    _finishLogin();
  }

  Future<void> _finishLogin() async {
    final token = widget.uri.queryParameters['token'] ?? '';
    final email = widget.uri.queryParameters['email'] ?? '';
    final fullName =
        widget.uri.queryParameters['fullName'] ??
        widget.uri.queryParameters['name'] ??
        widget.uri.queryParameters['username'] ??
        '';
    final avatarUrl =
        widget.uri.queryParameters['avatarUrl'] ??
        widget.uri.queryParameters['imageUrl'] ??
        widget.uri.queryParameters['photoUrl'] ??
        '';
    final isSignup = await TokenStore.takeOAuthSignupPending();

    if (isSignup) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginPage(
            redirectUri: Uri(
              path: '/login',
              queryParameters: {'oauthSignup': 'success', 'email': email},
            ),
          ),
        ),
        (route) => false,
      );
      return;
    }

    if (token.isNotEmpty) {
      await TokenStore.saveToken(
        token: token,
        email: email,
        fullName: fullName,
        avatarUrl: avatarUrl,
      );
    }

    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const MainPage()));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
