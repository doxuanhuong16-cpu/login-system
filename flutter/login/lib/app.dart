import 'package:flutter/material.dart';

import 'core/app_colors.dart';
import 'pages/forgot_password_page.dart';
import 'pages/login_page.dart';
import 'pages/main_page.dart';
import 'pages/oauth_success_page.dart';
import 'pages/signup_page.dart';

class AuthApp extends StatefulWidget {
  const AuthApp({super.key});

  @override
  State<AuthApp> createState() => _AuthAppState();
}

class _AuthAppState extends State<AuthApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auth',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.red),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
      routes: {
        '/login': (_) => const LoginPage(),
        '/signup': (_) => const SignUpPage(),
        '/forgot-password': (_) => const ForgotPasswordPage(),
        '/visual-search': (_) => const MainPage(),
        '/shop': (_) => const CategoriesPage(),
        '/shop/items': (_) => const CategoryItemsPage(),
        '/shop/tops': (_) => const WomenTopsPage(),
        '/sale': (_) => const SalePage(),
        '/profile': (_) => const ProfilePage(),
        '/orders': (_) => const MyOrdersPage(),
      },
      onGenerateRoute: (settings) {
        final uri = Uri.parse(settings.name ?? '');
        if (uri.path == '/login') {
          return MaterialPageRoute(builder: (_) => LoginPage(redirectUri: uri));
        }
        if (uri.path == '/signup') {
          return MaterialPageRoute(
            builder: (_) => SignUpPage(redirectUri: uri),
          );
        }
        if (uri.path == '/oauth2/success') {
          return MaterialPageRoute(builder: (_) => OAuthSuccessPage(uri: uri));
        }
        return null;
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginPage();
  }
}
