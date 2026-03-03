import 'package:flutter/material.dart';

class LoginBackHeader extends StatelessWidget {
  const LoginBackHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(height: 24),
        Text(
          'MindLog',
          style: TextStyle(
            fontSize: 36,
            fontFamily: 'GoogleSans',
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: Color(0xFF0F172C),
          ),
        ),
        SizedBox(height: 8),
        Text(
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