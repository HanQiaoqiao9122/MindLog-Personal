// lib/data/repositories/auth_repository.dart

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

  /// Ensure per-user rows exist (profile/preferences).
  Future<void> ensureUserDefaults();

  /// Update auth email (may require email confirmation depending on project settings).
  Future<UserResponse> changeEmail(String newEmail);

  /// Update auth password (no old password verification).
  Future<UserResponse> changePassword(String newPassword);

  /// Re-auth then update password (requires old password).
  Future<void> updatePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  });
}

class AuthRepository implements IAuthRepository {
  final SupabaseClient _client = SupabaseService.client;
  final ILocalStorageService _localStorage = LocalStorageService();

  @override
  Future<AuthResponse> signIn(String email, String password) async {
    final res = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    await saveLastLoginEmail(email);

    // Keep this: ensures DB rows exist right after login.
    await ensureUserDefaults();

    return res;
  }

  @override
  Future<void> ensureUserDefaults() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    // Explicit onConflict makes behavior stable/obvious.
    await _client.from('user_preferences').upsert({
      'user_id': user.id,
    }, onConflict: 'user_id');

    await _client.from('user_profile').upsert({
      'user_id': user.id,
    }, onConflict: 'user_id');
  }

  @override
  Future<void> saveLastLoginEmail(String email) async {
    final v = email.trim();
    if (v.isEmpty) return;
    await _localStorage.setLastLoginEmail(v);
  }
  Future<void> clearLastLoginEmail() async {
  await _localStorage.setLastLoginEmail('');
}

  @override
  Future<void> signOut() async {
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

  @override
  Future<UserResponse> changeEmail(String newEmail) async {
    final email = newEmail.trim();
    if (email.isEmpty) throw Exception('Email cannot be empty');

    try {
      final res = await _client.auth.updateUser(UserAttributes(email: email));
      await _localStorage.setLastLoginEmail(email);
      return res;
    } on AuthException catch (e) {
      throw Exception('Change email failed: ${e.message}');
    }
  }

  @override
  Future<UserResponse> changePassword(String newPassword) async {
    final pwd = newPassword.trim();
    if (pwd.isEmpty) throw Exception('Password cannot be empty');

    try {
      final res = await _client.auth.updateUser(UserAttributes(password: pwd));
      return res;
    } on AuthException catch (e) {
      throw Exception('Change password failed: ${e.message}');
    }
  }

  @override
  Future<void> updatePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    final e = email.trim();
    final cur = currentPassword;
    final next = newPassword;

    if (e.isEmpty) throw Exception('Email cannot be empty');
    if (cur.isEmpty) throw Exception('Current password cannot be empty');
    if (next.trim().isEmpty) throw Exception('New password cannot be empty');

    // 1) re-auth (will refresh session)
    await _client.auth.signInWithPassword(email: e, password: cur);

    // 2) update password
    await _client.auth.updateUser(UserAttributes(password: next));
  }
}
