// lib/data/model/user_profile.dart
class UserProfile {
  final String userId;
  final String? nickname;
  final String? avatarPath; // remote storage path
  final String? localAvatarPath; // local device path
  final DateTime? updatedAt;

  const UserProfile({
    required this.userId,
    this.nickname,
    this.avatarPath,
    this.localAvatarPath,
    this.updatedAt,
  });

  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['user_id'] as String,
      nickname: json['nickname'] as String?,
      avatarPath: json['avatar_path'] as String?,
      updatedAt: _parseDateTime(json['updated_at']),
      // localAvatarPath is local-only, never parsed from remote JSON
      localAvatarPath: null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'nickname': nickname,
      'avatar_path': avatarPath,
      'updated_at': updatedAt?.toIso8601String(),
      // localAvatarPath intentionally not included
    };
  }

  static const Object _unset = Object();

  UserProfile copyWith({
    Object? nickname = _unset,
    Object? avatarPath = _unset,
    Object? localAvatarPath = _unset,
    Object? updatedAt = _unset,
  }) {
    return UserProfile(
      userId: userId,
      nickname: identical(nickname, _unset)
          ? this.nickname
          : nickname as String?,
      avatarPath: identical(avatarPath, _unset)
          ? this.avatarPath
          : avatarPath as String?,
      localAvatarPath: identical(localAvatarPath, _unset)
          ? this.localAvatarPath
          : localAvatarPath as String?,
      updatedAt: identical(updatedAt, _unset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }
}
