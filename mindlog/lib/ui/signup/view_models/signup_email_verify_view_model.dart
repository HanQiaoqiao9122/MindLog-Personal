import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupEmailVerifyViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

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
  });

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
      await _supabase.auth.signInWithOtp(
        email: email,
      );
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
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
      _errorMessage = "Please enter the 6-digit code.";
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 验证邮箱
      await _supabase.auth.verifyOTP(
        type: OtpType.email,
        email: email,
        token: token,
      );

      // 验证成功后创建用户
      await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      onVerified();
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
    for (final c in codeControllers) {
      c.dispose();
    }
    super.dispose();
  }
}