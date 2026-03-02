import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/repositories/auth_repository.dart';

class SignupViewModel extends ChangeNotifier {
  final IAuthRepository _repository;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  SignupViewModel({IAuthRepository? repository})
    : _repository = repository ?? AuthRepository() {
    _init();
  }

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _init() {
    _user = _repository.currentUser;
    _loadLastLoginEmail();
    notifyListeners();

    _repository.authStateChanges.listen((state) {
      _user = state.session?.user;
      notifyListeners();
    });
  }

  Future<void> _loadLastLoginEmail() async {
  try {
    final lastEmail = await _repository.getLastLoginEmail();
    if (lastEmail != null && lastEmail.trim().isNotEmpty) {
      emailController.text = lastEmail;
      // password remain empty
      notifyListeners();
    }
  } catch (_) {
    // Ignore errors silently
  }
}

  Future<void> login(VoidCallback onSuccess) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final email = emailController.text.trim();
      final password = passwordController.text.trim();

      await _repository.signIn(email, password);
      await _repository.saveLastLoginEmail(email);
      onSuccess();

    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
