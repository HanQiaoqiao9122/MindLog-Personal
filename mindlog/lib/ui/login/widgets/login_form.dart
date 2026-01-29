import 'package:flutter/material.dart';
import '../view_models/login_veiw_model.dart';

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
      children: [
        TextField(
          controller: viewModel.emailController,
          decoration: const InputDecoration(
            labelText: 'Email',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: viewModel.passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: viewModel.isLoading ? null : onLogin,
            child: viewModel.isLoading
                ? const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  )
                : const Text('Login'),
          ),
        ),
      ],
    );
  }
}
