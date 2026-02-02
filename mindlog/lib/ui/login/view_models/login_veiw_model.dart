import 'package:flutter/material.dart';

class LoginViewModel extends ChangeNotifier {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> login(VoidCallback onSuccess) async {
    _isLoading = true;
    notifyListeners();

    // TODO: replace with Supabase / Firebase
    await Future.delayed(const Duration(seconds: 2));

    _isLoading = false;
    notifyListeners();

    onSuccess();
  }

  @override
  void dispose() {
    //emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
