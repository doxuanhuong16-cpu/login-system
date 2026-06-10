import 'package:flutter/material.dart';

import '../core/app_colors.dart';

class AuthLink extends StatelessWidget {
  const AuthLink({required this.text, required this.onPressed, super.key});

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.text,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          minimumSize: const Size(0, 28),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: const TextStyle(fontSize: 10)),
            const SizedBox(width: 6),
            const Text(
              '→',
              style: TextStyle(color: AppColors.red, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
