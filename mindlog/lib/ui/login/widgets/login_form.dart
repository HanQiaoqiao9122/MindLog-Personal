import 'package:flutter/material.dart';
import '../view_models/login_view_model.dart';
import 'package:go_router/go_router.dart';

class LoginForm extends StatelessWidget {
  final LoginViewModel viewModel;
  final VoidCallback onLogin;

  const LoginForm({
    super.key,
    required this.viewModel,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // EMAIL LABEL
        const Text(
          'EMAIL ADDRESS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Color(0xFF94A3B8), // slate-400
          ),
        ),
        const SizedBox(height: 8),

        // EMAIL INPUT
        TextField(
          controller: viewModel.emailController,
          decoration: _inputDecoration(
            hintText: 'name@example.com',
            icon: Icons.email_outlined,
          ),
        ),

        const SizedBox(height: 20),

        // PASSWORD LABEL
        const Text(
          'PASSWORD',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 8),

        // PASSWORD INPUT
        TextField(
          controller: viewModel.passwordController,
          obscureText: true,
          decoration: _inputDecoration(
            hintText: '••••••••',
            icon: Icons.lock_outline,
          ),
        ),

        const SizedBox(height: 32),

        // LOGIN BUTTON
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: viewModel.isLoading ? null : onLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: viewModel.isLoading
            ? const CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
              )
              : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: Colors.white,
                  ),
                ],
              ),
          ),
        ),

        const SizedBox(height: 48),

        TextButton(
          onPressed: (){
            viewModel.clearPassword();
            context.go('/signup');
          },
          child: const Text(
            'Don\'t have an account? Sign up',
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
    //required bool isPrefix,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 14,
      ),
      prefixIcon: Icon(
        icon,
        color: Color(0xFF94A3B8),
      ),
      filled: true,
      fillColor: const Color(0xFFF8FAFC), 
      contentPadding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }
}
