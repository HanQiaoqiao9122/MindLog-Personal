// lib/data/repositories/settings_crud_facade_repository.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'user_profile_repository.dart';
import 'user_preferences_repository.dart';

import '../model/user_profile.dart';
import '../model/user_preferences.dart';

abstract class ISettingsCrudFacadeRepository {
  // Notifiers for UI
  ValueNotifier<UserProfile?> get profileNotifier;
  ValueNotifier<UserPreferences?> get preferencesNotifier;

  // Auth
  User? get currentUser;
  Stream<AuthState> get authStateChanges;

  Future<AuthResponse> signIn(String email, String password);
  Future<void> signOut();

  Future<UserResponse> changeEmail(String newEmail);

  /// Simple password update (no old password verification)
  Future<UserResponse> changePassword(String newPassword);

  /// Re-auth then update password (requires old password)
  Future<void> updatePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  });

  Future<String?> getLastLoginEmail();
  Future<void> saveLastLoginEmail(String email);

  /// Ensure per-user rows exist (profile/preferences).
  Future<void> ensureDefaults();

  /// Load profile + preferences and update notifiers.
  Future<void> loadAll();

  // Profile CRUD
  Future<UserProfile?> loadProfile();
  Future<UserProfile> updateNickname(String nickname);

  /// Avatar upload is OPTIONAL: only call if user selected a file
  Future<UserProfile> uploadAvatarAndUpdateProfile(File file, {bool deleteOld});

  Future<String?> getAvatarUrl({int expiresInSeconds});

  // Preferences CRUD
  Future<UserPreferences?> loadPreferences();

  Future<UserPreferences> updatePreferences({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? focusAreas, // <-- UI term (maps to DB column `emphasis`)
    String? insightDepth,
  });

  Future<UserPreferences> resetPreferencesToDefault();
}

class SettingsCrudFacadeRepository implements ISettingsCrudFacadeRepository {
  final IAuthRepository _auth;
  final IUserProfileRepository _profile;
  final IUserPreferencesRepository _prefs;

  SettingsCrudFacadeRepository({
    IAuthRepository? auth,
    IUserProfileRepository? profile,
    IUserPreferencesRepository? prefs,
  }) : _auth = auth ?? AuthRepository(),
       _profile = profile ?? UserProfileRepository(),
       _prefs = prefs ?? UserPreferencesRepository();

  // Notifiers
  @override
  ValueNotifier<UserProfile?> get profileNotifier => _profile.profileNotifier;

  @override
  ValueNotifier<UserPreferences?> get preferencesNotifier =>
      _prefs.preferencesNotifier;

  // Auth
  @override
  User? get currentUser => _auth.currentUser;

  @override
  Stream<AuthState> get authStateChanges => _auth.authStateChanges;

  @override
  Future<AuthResponse> signIn(String email, String password) async {
    final res = await _auth.signIn(email, password);

    // Ensure DB rows exist + refresh settings screen
    await ensureDefaults();
    await loadAll();

    return res;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    profileNotifier.value = null;
    preferencesNotifier.value = null;
  }

  @override
  Future<UserResponse> changeEmail(String newEmail) =>
      _auth.changeEmail(newEmail);

  @override
  Future<UserResponse> changePassword(String newPassword) =>
      _auth.changePassword(newPassword);

  @override
  Future<void> updatePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) {
    return _auth.updatePassword(
      email: email,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  @override
  Future<String?> getLastLoginEmail() => _auth.getLastLoginEmail();

  @override
  Future<void> saveLastLoginEmail(String email) =>
      _auth.saveLastLoginEmail(email);

  @override
  Future<void> ensureDefaults() async {
    // One place, one responsibility:
    // ensure rows via dedicated repositories (idempotent).
    await Future.wait([_profile.ensure(), _prefs.ensure()]);
  }

  @override
  Future<void> loadAll() async {
    await Future.wait([loadProfile(), loadPreferences()]);
  }

  // Profile CRUD
  @override
  Future<UserProfile?> loadProfile() => _profile.load();

  @override
  Future<UserProfile> updateNickname(String nickname) =>
      _profile.updateNickname(nickname);

  @override
  Future<UserProfile> uploadAvatarAndUpdateProfile(
    File file, {
    bool deleteOld = true,
  }) {
    return _profile.uploadAndSetAvatar(file, deleteOld: deleteOld);
  }

  @override
  Future<String?> getAvatarUrl({int expiresInSeconds = 3600}) =>
      _profile.getAvatarSignedUrl(expiresInSeconds: expiresInSeconds);

  // Preferences CRUD
  @override
  Future<UserPreferences?> loadPreferences() => _prefs.load();

  @override
  Future<UserPreferences> updatePreferences({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? focusAreas,
    String? insightDepth,
  }) {
    // IMPORTANT:
    // - UI uses focusAreas (meaningful)
    // - Repo will map focusAreas -> DB column emphasis internally
    return _prefs.update(
      aiTone: aiTone,
      writingStyle: writingStyle,
      handleUnclear: handleUnclear,
      focusAreas: focusAreas,
      insightDepth: insightDepth,
    );
  }

  @override
  Future<UserPreferences> resetPreferencesToDefault() =>
      _prefs.resetToDefault();
}
