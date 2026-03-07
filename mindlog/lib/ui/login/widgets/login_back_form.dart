import 'package:flutter/material.dart';
import '../view_models/login_view_model.dart';
import 'package:go_router/go_router.dart';
import '../../../data/repositories/auth_repository.dart';
class LoginBackForm extends StatelessWidget {
  final LoginViewModel viewModel;
  final VoidCallback onLogin;

  const LoginBackForm({
    super.key,
    required this.viewModel,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = viewModel.avatarUrl;
    final email = viewModel.email;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 48),

        // Avatar
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: const Color(0xFFDBEAFE),
                foregroundImage: (avatar != null && avatar.isNotEmpty)
                    ? NetworkImage(avatar)
                    : null,
                child: (avatar == null || avatar.isEmpty)
                    ? const Icon(
                        Icons.person,
                        size: 52,
                        color: Color(0xFF2563EB),
                      )
                    : null,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Welcome text
        Text(
          'Welcome back',
          style: const TextStyle(
            fontSize: 24,
            fontFamily: 'GoogleSans',
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
            color: Color(0xFF0F172C),
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 8),

        // Email line
        Text(
          email.isEmpty ? '—' : email,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF94A3B8),
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 48),

        const Text(
          'ENTER YOUR PASSWORD',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Color(0xFF94A3B8),
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 12),

        // Password input
        TextField(
          controller: viewModel.passwordController,
          obscureText: true,
          decoration: _inputDecoration(
            hintText: '••••••••',
            icon: Icons.lock_outline,
          ),
        ),

        const SizedBox(height: 20),

        // Button
        SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: viewModel.isLoading ? null : onLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              elevation: 8,
              shadowColor: const Color(0x332563EB),
            ),
            child: viewModel.isLoading
                ? const CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Continue to Journal',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 10),
                      Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                    ],
                  ),
          ),
        ),

        const SizedBox(height: 48),

        TextButton(
          onPressed: () async{
            viewModel.clearPassword();
            await AuthRepository().clearLastLoginEmail();
            if (context.mounted) {
              context.go('/login');
            }
          },
          child: const Text(
            'Sign in as a different user',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF94A3B8),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 14,
      ),
      prefixIcon: Icon(icon, color: const Color(0xFF94A3B8)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
    );
  }
}