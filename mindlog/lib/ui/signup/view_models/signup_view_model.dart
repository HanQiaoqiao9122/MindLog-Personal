import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/repositories/signup_guard_repository.dart';

class SignupViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ISignupGuardRepository _signupGuardRepository;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  SignupViewModel({ISignupGuardRepository? signupGuardRepository})
      : _signupGuardRepository =
            signupGuardRepository ?? SignupGuardRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearPassword() {
    passwordController.clear();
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

  Future<void> sendVerificationCode({
    required VoidCallback onCodeSent,
  }) async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (!isValidEmail(email)) {
      _errorMessage = "Please enter a valid email address.";
      notifyListeners();
      return;
    }

    if (!isValidPassword(password)) {
      _errorMessage =
          "Password must be at least 8 characters and include uppercase, lowercase, number, and symbol.";
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final exists = await _signupGuardRepository.checkEmailExists(email);
      if (exists) {
        _errorMessage = 'This email is already registered.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      await _supabase.auth.signInWithOtp(
        email: email,
      );

      onCodeSent();
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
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