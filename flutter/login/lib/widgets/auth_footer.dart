import 'package:flutter/material.dart';

import 'social_buttons.dart';

class AuthFooter extends StatelessWidget {
  const AuthFooter({
    required this.caption,
    required this.onGoogle,
    required this.onFacebook,
    super.key,
  });

  final String caption;
  final VoidCallback onGoogle;
  final VoidCallback onFacebook;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SocialCaption(text: caption),
        const SizedBox(height: 14),
        SocialButtons(onGoogle: onGoogle, onFacebook: onFacebook),
        const SizedBox(height: 44),
      ],
    );
  }
}
