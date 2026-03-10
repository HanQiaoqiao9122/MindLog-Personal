import 'package:flutter/material.dart';
import '../../../data/repositories/auth_repository.dart';

class SignupViewModel extends ChangeNotifier {
  final IAuthRepository _authRepository;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  SignupViewModel({IAuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearPassword() {
    passwordController.clear();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  bool isValidEmail(String email) {
    final reg = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return reg.hasMatch(email);
  }

  bool isValidPassword(String password) {
    final reg =
        RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[\W_]).{8,}$');
    return reg.hasMatch(password);
  }

  Future<SignUpFlowResult?> startSignup() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (!isValidEmail(email)) {
      _errorMessage = 'Please enter a valid email address.';
      notifyListeners();
      return null;
    }

    if (!isValidPassword(password)) {
      _errorMessage =
          'Password must be at least 8 characters and include uppercase, lowercase, number, and symbol.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authRepository.startSignUpFlow(email, password);
      return result;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}