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
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Reflect. Understand. Grow.',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}
