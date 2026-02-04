import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../services/local_storage_service.dart';

abstract class IAuthRepository {
  Future<AuthResponse> signIn(String email, String password);
  Future<void> signOut();
  User? get currentUser;
  Stream<AuthState> get authStateChanges;
  Future<String?> getLastLoginEmail();
  Future<void> saveLastLoginEmail(String email);
}

class AuthRepository implements IAuthRepository {
  final SupabaseClient _client = SupabaseService.client;
  final ILocalStorageService _localStorage = LocalStorageService();
  
  @override
  Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> saveLastLoginEmail(String email) async {
  if (email.trim().isEmpty) return;
  await _localStorage.setLastLoginEmail(email.trim());
}


  @override
  Future<void> signOut() async {
    // Store the email before signing out
    final email = currentUser?.email;
    if (email != null && email.trim().isNotEmpty) {
      await _localStorage.setLastLoginEmail(email.trim());
    }
    await _client.auth.signOut();
  }

  @override
  User? get currentUser => _client.auth.currentUser;

  @override
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;
  
  @override
  Future<String?> getLastLoginEmail() {
    return _localStorage.getLastLoginEmail();
  }

}
