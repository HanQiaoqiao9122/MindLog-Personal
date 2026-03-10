import 'package:flutter/material.dart';
import '../../../data/repositories/auth_repository.dart';

class SignupEmailVerifyViewModel extends ChangeNotifier {
  final IAuthRepository _authRepository;

  final String email;
  final String password;

  final List<TextEditingController> codeControllers =
      List.generate(6, (_) => TextEditingController());

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  SignupEmailVerifyViewModel({
    required this.email,
    required this.password,
    IAuthRepository? authRepository,
  }) : _authRepository = authRepository ?? AuthRepository();

  String get code => codeControllers.map((c) => c.text.trim()).join();

  bool get isCodeComplete =>
      code.length == 6 && !code.contains(RegExp(r'\s'));

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> resendCode() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authRepository.resendSignupOtp(email);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> verify({
    required VoidCallback onVerified,
  }) async {
    final token = code;

    if (token.length != 6) {
      _errorMessage = 'Please enter the 6-digit code.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authRepository.verifySignupOtp(
        email: email,
        token: token,
      );

      onVerified();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final c in codeControllers) {
      c.dispose();
    }
    super.dispose();
  }
}