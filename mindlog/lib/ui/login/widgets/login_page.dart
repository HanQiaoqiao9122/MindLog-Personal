import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../view_models/login_view_model.dart';
import 'login_form.dart';
import 'login_header.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginPage({super.key, required this.onLoginSuccess});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginViewModel viewModel;

  @override
  void initState() {
    super.initState();
    final authRepository = context.read<IAuthRepository>();
    viewModel = LoginViewModel(repository: authRepository);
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
      backgroundColor: Color(0xFFFFFFFF),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              
              const LoginHeader(),
              const SizedBox(height: 40),
              LoginForm(
                viewModel: viewModel,
                onLogin: () {
                  viewModel.login(widget.onLoginSuccess);
                },
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
