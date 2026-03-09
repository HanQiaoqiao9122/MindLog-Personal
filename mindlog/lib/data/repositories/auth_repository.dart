// lib/data/repositories/auth_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import '../services/local_storage_service.dart';

enum SignUpFlowStatus {
  verifyRequired, // new user OR already registered but not verified
  forgotPasswordRequired, // already registered and likely verified
}

class SignUpFlowResult {
  final SignUpFlowStatus status;
  final String message;
  final bool isNewUser;

  const SignUpFlowResult({
    required this.status,
    required this.message,
    required this.isNewUser,
  });
}

abstract class IAuthRepository {
  Future<AuthResponse> signIn(String email, String password);

  Future<AuthResponse> signUp(String email, String password);

  /// Product-level signup entry
  Future<SignUpFlowResult> startSignUpFlow(String email, String password);

  Future<AuthResponse> verifySignupOtp({
    required String email,
    required String token,
  });

  Future<void> resendSignupOtp(String email);

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
  User? get currentUser;
  Stream<AuthState> get authStateChanges;

  Future<String?> getLastLoginEmail();
  Future<void> saveLastLoginEmail(String email);
  Future<void> clearLastLoginEmail();

  Future<void> ensureUserDefaults();

  Future<UserResponse> changeEmail(String newEmail);
  Future<UserResponse> changePassword(String newPassword);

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
    final e = email.trim();
    final p = password;

    if (e.isEmpty) throw Exception('Email cannot be empty');
    if (p.isEmpty) throw Exception('Password cannot be empty');

    try {
      final res = await _client.auth.signInWithPassword(email: e, password: p);

      await saveLastLoginEmail(e);
      await ensureUserDefaults();

      return res;
    } on AuthException catch (e) {
      throw Exception('Sign in failed: ${e.message}');
    }
  }

  @override
  Future<AuthResponse> signUp(String email, String password) async {
    final e = email.trim();
    final p = password;

    if (e.isEmpty) throw Exception('Email cannot be empty');
    if (p.isEmpty) throw Exception('Password cannot be empty');

    try {
      final res = await _client.auth.signUp(email: e, password: p);

      await saveLastLoginEmail(e);

      // Do not call ensureUserDefaults() here.
      // With confirm email enabled, session is commonly null here.
      return res;
    } on AuthException catch (e) {
      throw Exception('Sign up failed: ${e.message}');
    }
  }

  @override
  Future<SignUpFlowResult> startSignUpFlow(
    String email,
    String password,
  ) async {
    final e = email.trim();
    final p = password;

    if (e.isEmpty) throw Exception('Email cannot be empty');
    if (p.isEmpty) throw Exception('Password cannot be empty');

    await saveLastLoginEmail(e);

    try {
      final res = await signUp(e, p);

      // --- Critical cover:
      // Some Supabase setups may not throw for existing confirmed users.
      // Instead, signUp can return an obfuscated / fake user-like object.
      // If it looks like that kind of response, do NOT send user to verify page.
      if (_looksLikeObfuscatedExistingUser(res)) {
        return const SignUpFlowResult(
          status: SignUpFlowStatus.forgotPasswordRequired,
          message:
              'This email is already registered. Please go to Forgot Password.',
          isNewUser: false,
        );
      }

      // Normal fresh signup
      return const SignUpFlowResult(
        status: SignUpFlowStatus.verifyRequired,
        message:
            'Signup successful. Verification code has been sent to your email.',
        isNewUser: true,
      );
    } catch (err) {
      final msg = err.toString().toLowerCase();

      if (_looksLikeAlreadyRegistered(msg)) {
        try {
          await resendSignupOtp(e);

          return const SignUpFlowResult(
            status: SignUpFlowStatus.verifyRequired,
            message:
                'This email is already registered but not verified yet. A new verification code has been sent.',
            isNewUser: false,
          );
        } catch (_) {
          // Best-effort fallback:
          // If resend fails here, product-wise we route user to forgot password.
          return const SignUpFlowResult(
            status: SignUpFlowStatus.forgotPasswordRequired,
            message:
                'This email is already registered. Please go to Forgot Password.',
            isNewUser: false,
          );
        }
      }

      rethrow;
    }
  }

  @override
  Future<AuthResponse> verifySignupOtp({
    required String email,
    required String token,
  }) async {
    final e = email.trim();
    final t = token.trim();

    if (e.isEmpty) throw Exception('Email cannot be empty');
    if (t.isEmpty) throw Exception('Verification code cannot be empty');

    try {
      final res = await _client.auth.verifyOTP(
        email: e,
        token: t,
        type: OtpType.email,
      );

      await saveLastLoginEmail(e);
      await ensureUserDefaults();

      return res;
    } on AuthException catch (e) {
      throw Exception('Verify code failed: ${e.message}');
    }
  }

  @override
  Future<void> resendSignupOtp(String email) async {
    final e = email.trim();
    if (e.isEmpty) throw Exception('Email cannot be empty');

    try {
      await _client.auth.resend(type: OtpType.signup, email: e);
    } on AuthException catch (e) {
      throw Exception('Resend code failed: ${e.message}');
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final e = email.trim();
    if (e.isEmpty) throw Exception('Email cannot be empty');

    try {
      await _client.auth.resetPasswordForEmail(e);
      await saveLastLoginEmail(e);
    } on AuthException catch (e) {
      throw Exception('Send password reset email failed: ${e.message}');
    }
  }

  @override
  Future<void> ensureUserDefaults() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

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
  Future<String?> getLastLoginEmail() {
    return _localStorage.getLastLoginEmail();
  }

  @override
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

    await _client.auth.signInWithPassword(email: e, password: cur);
    await _client.auth.updateUser(UserAttributes(password: next));
  }

  bool _looksLikeAlreadyRegistered(String message) {
    return message.contains('already registered') ||
        message.contains('user already registered') ||
        message.contains('already exists') ||
        message.contains('registered');
  }

  bool _looksLikeObfuscatedExistingUser(AuthResponse res) {
    final user = res.user;
    if (user == null) return false;

    final identities = user.identities;
    final hasNoIdentities = identities == null || identities.isEmpty;

    // Common "not a real fresh signup" signals:
    // - no session
    // - no identities
    // This is used as a best-effort guard against misclassifying an existing user
    // as a fresh signup.
    return res.session == null && hasNoIdentities;
  }
}
