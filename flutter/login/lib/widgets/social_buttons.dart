import 'package:flutter/material.dart';

class SocialCaption extends StatelessWidget {
  const SocialCaption({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF252525),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class SocialButtons extends StatelessWidget {
  const SocialButtons({
    required this.onGoogle,
    required this.onFacebook,
    super.key,
  });

  final VoidCallback onGoogle;
  final VoidCallback onFacebook;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SocialButton(
          assetPath: 'assets/images/google.png',
          iconSize: 24,
          onPressed: onGoogle,
        ),
        const SizedBox(width: 18),
        SocialButton(
          assetPath: 'assets/images/Facebook.png',
          iconSize: 24,
          onPressed: onFacebook,
        ),
      ],
    );
  }
}

class SocialButton extends StatelessWidget {
  const SocialButton({
    required this.assetPath,
    required this.onPressed,
    this.iconSize = 20,
    super.key,
  });

  final String assetPath;
  final VoidCallback onPressed;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Center(
              child: Image.asset(
                assetPath,
                width: iconSize,
                height: iconSize,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
