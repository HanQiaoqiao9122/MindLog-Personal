import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  final IAuthRepository _repository;
  User? _user;
  bool _isLoading = true;

  AuthProvider({IAuthRepository? repository})
    : _repository = repository ?? AuthRepository() {
    _init();
  }

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;

  void _init() {
    _user = _repository.currentUser;
    _isLoading = false;
    notifyListeners();

    _repository.authStateChanges.listen((state) {
      _user = state.session?.user;
      notifyListeners();
    });
  }

  Future<void> signIn(String email, String password) async {
    try {
      await _repository.signIn(email, password);
    } catch (e) {
      // Propagation of error to ViewModel
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
  }
}
