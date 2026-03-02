import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../view_models/signup_view_model.dart';
import 'signup_form.dart';
import 'signup_header.dart';

class SignupPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const SignupPage({super.key, required this.onLoginSuccess});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  late final SignupViewModel viewModel;

  @override
  void initState() {
    super.initState();
    final authRepository = context.read<IAuthRepository>();
    viewModel = SignupViewModel(repository: authRepository);
    viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    if (viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(viewModel.errorMessage!)));
    }
    if (mounted) setState(() {});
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
              const SignupHeader(),
              const SizedBox(height: 40),
              SignupForm(
                viewModel: viewModel,
                onLogin: () {
                  viewModel.login(widget.onLoginSuccess);
                },
              ),
              const SizedBox(height: 40), 
            ],
          ),
        ),
      ),
    );
  }
}
