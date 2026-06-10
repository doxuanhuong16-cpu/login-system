import 'package:flutter/material.dart';

class AuthContent extends StatelessWidget {
  const AuthContent({
    required this.form,
    this.footer,
    this.topSpacing = 64,
    super.key,
  });

  final Widget form;
  final Widget? footer;
  final double topSpacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: topSpacing),
        form,
        if (footer != null) ...[const Spacer(), footer!],
      ],
    );
  }
}
