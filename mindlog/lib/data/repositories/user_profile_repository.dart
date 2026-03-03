import 'dart:io';
import 'package:flutter/foundation.dart';
import '../model/user_profile.dart';
import 'user_profile_remote_data_source.dart';
import 'avatar_remote_data_source.dart';

// =========================================================
// 1) Interface FIRST
// =========================================================
abstract class IUserProfileRepository {
  ValueNotifier<UserProfile?> get profileNotifier;

  // C (Create-if-not-exist)
  Future<void> ensure();

  // R (Read)
  Future<UserProfile?> load();

  // U (Update)
  Future<UserProfile> updateNickname(String nickname);
  Future<UserProfile> updateAvatarPath(String avatarPath);

  /// Upload to Storage(`avatars`) then update profile.avatar_path (OPTIONAL flow)
  Future<UserProfile> uploadAndSetAvatar(File file, {bool deleteOld = true});

  /// For UI display
  Future<String?> getAvatarSignedUrl({int expiresInSeconds});

  // D (Delete-like / Reset)
  /// Clear avatar_path to NULL, optionally delete storage object.
  Future<UserProfile> clearAvatar({bool deleteFromStorage = true});

  /// Optional: clear nickname to NULL
  Future<UserProfile> clearNickname();

  /// Optional: reset both nickname + avatar
  Future<UserProfile> resetProfile({bool deleteAvatarFromStorage = true});
}

// =========================================================
// 2) Implementation BELOW
// =========================================================
class UserProfileRepository implements IUserProfileRepository {
  final IUserProfileRemoteDataSource _remote;
  final IAvatarRemoteDataSource _avatarRemote;

  final ValueNotifier<UserProfile?> _notifier = ValueNotifier(null);

  UserProfileRepository({
    IUserProfileRemoteDataSource? remote,
    IAvatarRemoteDataSource? avatarRemote,
  }) : _remote = remote ?? SupabaseUserProfileRemoteDataSource(),
       _avatarRemote = avatarRemote ?? SupabaseAvatarRemoteDataSource();

  @override
  ValueNotifier<UserProfile?> get profileNotifier => _notifier;

  @override
  Future<void> ensure() async {
    await _remote.ensureMyProfileRow();
  }

  @override
  Future<UserProfile?> load() async {
    await ensure();
    final p = await _remote.fetchMyProfile();
    _notifier.value = p;
    return p;
  }

  @override
  Future<UserProfile> updateNickname(String nickname) async {
    final v = nickname.trim();
    if (v.isEmpty) throw Exception('Nickname cannot be empty');

    final p = await _remote.upsertMyProfile(nickname: v);
    _notifier.value = p;
    return p;
  }

  @override
  Future<UserProfile> updateAvatarPath(String avatarPath) async {
    final v = avatarPath.trim();
    if (v.isEmpty) throw Exception('avatarPath cannot be empty');

    final p = await _remote.upsertMyProfile(avatarPath: v);
    _notifier.value = p;
    return p;
  }

  @override
  Future<UserProfile> uploadAndSetAvatar(
    File file, {
    bool deleteOld = true,
  }) async {
    // Ensure we have current profile (for old avatar path)
    final current = _notifier.value ?? await load();
    final oldPath = current?.avatarPath;

    // 1) upload new file
    final newPath = await _avatarRemote.uploadAvatar(file);

    // 2) update DB profile
    final updated = await updateAvatarPath(newPath);

    // 3) optional: delete old avatar file
    if (deleteOld &&
        oldPath != null &&
        oldPath.isNotEmpty &&
        oldPath != newPath) {
      try {
        await _avatarRemote.deleteAvatar(oldPath);
      } catch (_) {
        // do not fail user flow if old deletion fails
      }
    }

    return updated;
  }

  @override
  Future<String?> getAvatarSignedUrl({int expiresInSeconds = 3600}) async {
    final profile = _notifier.value ?? await load();
    final path = profile?.avatarPath;
    if (path == null || path.isEmpty) return null;

    return _avatarRemote.createAvatarSignedUrl(
      path,
      expiresInSeconds: expiresInSeconds,
    );
  }

  @override
  Future<UserProfile> clearAvatar({bool deleteFromStorage = true}) async {
    // Get old path for optional storage deletion
    final current = _notifier.value ?? await load();
    if (current == null) throw Exception('Profile not found');

    final oldPath = current.avatarPath;

    // 1) set avatar_path = NULL in DB
    final updated = await _remote.clearMyAvatarPath();
    _notifier.value = updated;

    // 2) optionally delete storage object
    if (deleteFromStorage && oldPath != null && oldPath.isNotEmpty) {
      try {
        await _avatarRemote.deleteAvatar(oldPath);
      } catch (_) {
        // do not fail user flow
      }
    }

    return updated;
  }

  @override
  Future<UserProfile> clearNickname() async {
    final updated = await _remote.clearMyNickname();
    _notifier.value = updated;
    return updated;
  }

  @override
  Future<UserProfile> resetProfile({
    bool deleteAvatarFromStorage = true,
  }) async {
    // Clear avatar first (so we can still delete storage reliably),
    // then clear nickname.
    await clearAvatar(deleteFromStorage: deleteAvatarFromStorage);
    final afterNick = await clearNickname();
    return afterNick;
  }
}
