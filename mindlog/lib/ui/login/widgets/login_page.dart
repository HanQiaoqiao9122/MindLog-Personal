import 'package:flutter/material.dart';
import '../view_models/login_veiw_model.dart';
import 'login_form.dart';
import 'login_header.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginPage({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginViewModel viewModel;

  @override
  void initState() {
    super.initState();
    viewModel = LoginViewModel();
    viewModel.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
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
