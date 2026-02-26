import 'dart:io';
import 'package:flutter/foundation.dart';

import '../model/user_profile.dart';
import 'user_profile_remote_data_source.dart';
import 'avatar_remote_data_source.dart';

abstract class IUserProfileRepository {
  ValueNotifier<UserProfile?> get profileNotifier;

  Future<UserProfile?> load();
  Future<UserProfile> updateNickname(String nickname);
  Future<UserProfile> updateAvatarPath(String avatarPath);

  /// Upload to Storage(`avatars`) then update profile.avatar_path
  Future<UserProfile> uploadAndSetAvatar(File file, {bool deleteOld = true});

  /// For UI display
  Future<String?> getAvatarSignedUrl({int expiresInSeconds});

  Future<void> ensure();
}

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
    final p = await _remote.upsertMyProfile(nickname: nickname);
    _notifier.value = p;
    return p;
  }

  @override
  Future<UserProfile> updateAvatarPath(String avatarPath) async {
    final p = await _remote.upsertMyProfile(avatarPath: avatarPath);
    _notifier.value = p;
    return p;
  }

  @override
  Future<UserProfile> uploadAndSetAvatar(
    File file, {
    bool deleteOld = true,
  }) async {
    // make sure we have current profile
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
}
