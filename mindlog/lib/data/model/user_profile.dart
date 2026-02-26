class UserProfile {
  final String userId;
  final String? nickname;
  final String? avatarPath;
  final DateTime? updatedAt;

  UserProfile({
    required this.userId,
    this.nickname,
    this.avatarPath,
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'nickname': nickname,
      'avatar_path': avatarPath,
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  UserProfile copyWith({String? nickname, String? avatarPath}) {
    return UserProfile(
      userId: userId,
      nickname: nickname ?? this.nickname,
      avatarPath: avatarPath ?? this.avatarPath,
      updatedAt: updatedAt,
    );
  }
}
