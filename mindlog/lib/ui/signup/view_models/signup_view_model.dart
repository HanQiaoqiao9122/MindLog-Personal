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

  /// basic email format check (enough for UI)
  bool isValidEmail(String email) {
    final e = email.trim();
    final reg = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return reg.hasMatch(e);
  }

  /// you can tune this rule
  bool isValidPassword(String password) {
    return password.trim().length >= 6;
  }

  /// Sign up and trigger email OTP
  Future<void> signUp({
    required VoidCallback onSuccessNavigateToVerify,
  }) async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    // UI validation here
    if (!isValidEmail(email)) {
      _errorMessage = 'Please enter a valid email address.';
      notifyListeners();
      return;
    }
    if (!isValidPassword(password)) {
      _errorMessage = 'Password must be at least 6 characters.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // This will send confirmation/OTP email depending on your Supabase Auth settings.
      await _supabase.auth.signUp(email: email, password: password);

      // Clear password for safety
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
<<<<<<< HEAD
}
=======
}
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
