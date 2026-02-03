import 'package:flutter/material.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/images/login/loginimg.png',
          height: 160,
        ),
        const SizedBox(height: 24),
        const Text(
          'MindLog',
          style: TextStyle(
            fontSize: 36,
            fontFamily: 'sans-serif',
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            color: Color(0xFF0F172C),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Reflect. Understand. Grow.',
          style: TextStyle(color: Color(0xFF0F172C)),
        ),
      ],
    );
  }
}
