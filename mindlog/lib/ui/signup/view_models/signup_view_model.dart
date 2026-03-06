import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearPassword() {
    passwordController.clear();
    notifyListeners();
  }

  bool isValidEmail(String email) {
    final e = email.trim();
    final reg = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return reg.hasMatch(e);
  }

  Future<void> signUp({
    required VoidCallback onSuccessNavigateToVerify,
  }) async {
    final email = emailController.text.trim();

    if (!isValidEmail(email)) {
      _errorMessage = 'Please enter a valid email address.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Email OTP flow
      // This sends a 6-digit code to the email.
      await _supabase.auth.signInWithOtp(
        email: email,
      );

      // password is not used in Email OTP flow
      passwordController.clear();

      onSuccessNavigateToVerify();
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