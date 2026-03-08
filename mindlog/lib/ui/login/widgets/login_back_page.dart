import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../view_models/login_view_model.dart';
import 'login_back_form.dart';
import 'login_back_header.dart';

class LoginBackPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginBackPage({super.key, required this.onLoginSuccess});

  @override
  State<LoginBackPage> createState() => _LoginBackPageState();
}

class _LoginBackPageState extends State<LoginBackPage> {
  late final LoginViewModel viewModel;

  @override
  void initState() {
    super.initState();

    viewModel = LoginViewModel(
      authRepository: AuthRepository(),
      userProfileRepository: UserProfileRepository(),
    );

    viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    final msg = viewModel.errorMessage;
    if (msg != null && msg.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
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
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LoginBackHeader(),
              LoginBackForm(
                viewModel: viewModel,
                onLogin: () => viewModel.login(widget.onLoginSuccess),
              ),
            ],
          ),
        ),
      ),
    );
  }
}