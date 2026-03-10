import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../view_models/signup_view_model.dart';
import 'signup_form.dart';
import '../../login/widgets/login_header.dart';
import '../../../data/repositories/auth_repository.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  late final SignupViewModel viewModel;

  @override
  void initState() {
    super.initState();
    viewModel = SignupViewModel();
    viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    final msg = viewModel.errorMessage;
    if (msg != null && msg.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
      viewModel.clearError();
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _handleSignup() async {
    final result = await viewModel.startSignup();
    if (!mounted || result == null) return;

    if (result.status == SignUpFlowStatus.verifyRequired) {
      final email = viewModel.emailController.text.trim();
      final password = viewModel.passwordController.text;

      context.go(
        '/signup/verify',
        extra: {
          'email': email,
          'password': password,
        },
      );
      return;
    }
    else if (result.status == SignUpFlowStatus.successDirect){
      final email = viewModel.emailController.text.trim();
      final password = viewModel.passwordController.text;

      context.go(
        '/onboarding/nickname',
        extra: {
          'email': email,
          'password': password,
        },
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  @override
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LoginHeader(),
              const SizedBox(height: 40),
              SignupForm(
                viewModel: viewModel,
                onSignup: _handleSignup,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}