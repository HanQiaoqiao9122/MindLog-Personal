import 'package:flutter/material.dart';

class SignupHeader extends StatelessWidget {
  const SignupHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/images/login/loginimg.png',
          height: 230,
        ),
        const SizedBox(height: 24),
        const Text(
          'MindLog',
          style: TextStyle(
            fontSize: 36,
            fontFamily: 'GoogleSans',
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: Color(0xFF0F172C),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'YOUR AI-POWERED SAFE SPACE.',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF64748B),
            letterSpacing: 0.5,
            fontWeight: FontWeight.w700,
            ),
        ),
      ],
    );
  }
}
