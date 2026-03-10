// lib/data/repositories/user_profile_repository.dart
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../model/user_profile.dart';
import 'avatar_local_data_source.dart';
import 'avatar_remote_data_source.dart';
import 'user_profile_remote_data_source.dart';

// =========================================================
// 1) Interface FIRST
// =========================================================
abstract class IUserProfileRepository {
  ValueNotifier<UserProfile?> get profileNotifier;

  Future<void> ensure();

  Future<UserProfile?> load();

  Future<UserProfile> updateNickname(String nickname);
  Future<UserProfile> updateAvatarPath(String avatarPath);

  /// Upload to Storage(`avatars`), save local cache, then update profile.avatar_path
  Future<UserProfile> uploadAndSetAvatar(File file, {bool deleteOld = true});

  /// UI can use this first for offline display
  Future<String?> getAvatarLocalPath();

  /// For online fallback display
  Future<String?> getAvatarSignedUrl({int expiresInSeconds});

  /// Explicitly refresh local avatar cache from remote if possible
  Future<String?> refreshAvatarLocalCache({int expiresInSeconds});

  Future<UserProfile> clearAvatar({bool deleteFromStorage = true});

  Future<UserProfile> clearNickname();

  Future<UserProfile> resetProfile({bool deleteAvatarFromStorage = true});
}

// =========================================================
// 2) Implementation BELOW
// =========================================================
class UserProfileRepository implements IUserProfileRepository {
  final IUserProfileRemoteDataSource _remote;
  final IAvatarRemoteDataSource _avatarRemote;
  final IAvatarLocalDataSource _avatarLocal;

  final ValueNotifier<UserProfile?> _notifier = ValueNotifier(null);

  UserProfileRepository({
    IUserProfileRemoteDataSource? remote,
    IAvatarRemoteDataSource? avatarRemote,
    IAvatarLocalDataSource? avatarLocal,
  }) : _remote = remote ?? SupabaseUserProfileRemoteDataSource(),
       _avatarRemote = avatarRemote ?? SupabaseAvatarRemoteDataSource(),
       _avatarLocal = avatarLocal ?? AvatarLocalDataSource();

  @override
  ValueNotifier<UserProfile?> get profileNotifier => _notifier;

  @override
  Future<void> ensure() async {
    await _remote.ensureMyProfileRow();
  }

  @override
  Future<UserProfile?> load() async {
    UserProfile? remoteProfile = await _remote.fetchMyProfile();

    // create row only when missing
    if (remoteProfile == null) {
      await ensure();
      remoteProfile = await _remote.fetchMyProfile();
    }

    if (remoteProfile == null) {
      _notifier.value = null;
      return null;
    }

    String? localPath = await _avatarLocal.getLocalAvatarPath();

    // If there is remote avatar but local cache missing, try to warm local cache.
    if ((localPath == null || localPath.isEmpty) &&
        remoteProfile.avatarPath != null &&
        remoteProfile.avatarPath!.isNotEmpty) {
      try {
        localPath = await refreshAvatarLocalCache();
      } catch (_) {
        // ignore warm-cache failure, profile can still work online
      }
    }

    final merged = remoteProfile.copyWith(localAvatarPath: localPath);
    _notifier.value = merged;
    return merged;
  }

  @override
  Future<UserProfile> updateNickname(String nickname) async {
    final v = nickname.trim();
    if (v.isEmpty) throw Exception('Nickname cannot be empty');

    final current = _notifier.value ?? await load();
    final updatedRemote = await _remote.upsertMyProfile(nickname: v);

    final merged = updatedRemote.copyWith(
      localAvatarPath: current?.localAvatarPath,
    );
    _notifier.value = merged;
    return merged;
  }

  @override
  Future<UserProfile> updateAvatarPath(String avatarPath) async {
    final v = avatarPath.trim();
    if (v.isEmpty) throw Exception('avatarPath cannot be empty');

    final current = _notifier.value ?? await load();
    final updatedRemote = await _remote.upsertMyProfile(avatarPath: v);

    final merged = updatedRemote.copyWith(
      localAvatarPath: current?.localAvatarPath,
    );
    _notifier.value = merged;
    return merged;
  }

  @override
  Future<UserProfile> uploadAndSetAvatar(
    File file, {
    bool deleteOld = true,
  }) async {
    final current = _notifier.value ?? await load();
    final oldStoragePath = current?.avatarPath;

    // 1) upload remote
    final newStoragePath = await _avatarRemote.uploadAvatar(file);

    // 2) save local cache
    final newLocalPath = await _avatarLocal.saveAvatarFile(file);

    // 3) update DB profile
    final updatedRemote = await _remote.upsertMyProfile(
      avatarPath: newStoragePath,
    );

    final merged = updatedRemote.copyWith(localAvatarPath: newLocalPath);
    _notifier.value = merged;

    // 4) optional remove old remote object
    if (deleteOld &&
        oldStoragePath != null &&
        oldStoragePath.isNotEmpty &&
        oldStoragePath != newStoragePath) {
      try {
        await _avatarRemote.deleteAvatar(oldStoragePath);
      } catch (_) {
        // do not fail user flow if old deletion fails
      }
    }

    return merged;
  }

  @override
  Future<String?> getAvatarLocalPath() async {
    final current = _notifier.value;
    final currentPath = current?.localAvatarPath;
    if (currentPath != null &&
        currentPath.isNotEmpty &&
        await _avatarLocal.exists(currentPath)) {
      return currentPath;
    }

    final stored = await _avatarLocal.getLocalAvatarPath();
    if (stored == null) return null;

    final profile = _notifier.value;
    if (profile != null) {
      _notifier.value = profile.copyWith(localAvatarPath: stored);
    }
    return stored;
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
  Future<String?> refreshAvatarLocalCache({int expiresInSeconds = 3600}) async {
    final profile = _notifier.value ?? await load();
    final storagePath = profile?.avatarPath;
    if (storagePath == null || storagePath.isEmpty) return null;

    final signedUrl = await _avatarRemote.createAvatarSignedUrl(
      storagePath,
      expiresInSeconds: expiresInSeconds,
    );

    final bytes = await _avatarRemote.downloadAvatarBytesFromSignedUrl(
      signedUrl,
    );

    final ext = p.extension(storagePath).toLowerCase();
    final localPath = await _avatarLocal.cacheAvatarFromBytes(
      bytes,
      fileExtension: ext.isEmpty ? '.png' : ext,
    );

    final current = _notifier.value;
    if (current != null) {
      _notifier.value = current.copyWith(localAvatarPath: localPath);
    }

    return localPath;
  }

  @override
  Future<UserProfile> clearAvatar({bool deleteFromStorage = true}) async {
    final current = _notifier.value ?? await load();
    if (current == null) throw Exception('Profile not found');

    final oldStoragePath = current.avatarPath;

    // 1) clear DB field
    final updatedRemote = await _remote.clearMyAvatarPath();

    // 2) clear local cache
    await _avatarLocal.clearLocalAvatar();

    final merged = updatedRemote.copyWith(localAvatarPath: null);
    _notifier.value = merged;

    // 3) optional remove remote object
    if (deleteFromStorage &&
        oldStoragePath != null &&
        oldStoragePath.isNotEmpty) {
      try {
        await _avatarRemote.deleteAvatar(oldStoragePath);
      } catch (_) {
        // do not fail user flow
      }
    }

    return merged;
  }

  @override
  Future<UserProfile> clearNickname() async {
    final current = _notifier.value ?? await load();
    final updatedRemote = await _remote.clearMyNickname();

    final merged = updatedRemote.copyWith(
      localAvatarPath: current?.localAvatarPath,
    );
    _notifier.value = merged;
    return merged;
  }

  @override
  Future<UserProfile> resetProfile({
    bool deleteAvatarFromStorage = true,
  }) async {
    await clearAvatar(deleteFromStorage: deleteAvatarFromStorage);
    final afterNick = await clearNickname();
    return afterNick;
  }
}
