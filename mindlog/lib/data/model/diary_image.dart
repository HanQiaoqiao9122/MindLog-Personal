// lib/data/model/diary_image.dart

class DiaryImage {
  final String id;
  final String? userId;

  /// Remote diary id (Supabase diaries.id)
  final String diaryId;

  /// Remote storage path (Supabase Storage object path)
  /// For backward compatibility with your existing DB column name `storage_path`.
  final String remotePath;

  /// Local-only (optional)
  final String? cameraPath;
  final String? localPath;

  final DateTime createdAt;

  DiaryImage({
    required this.id,
    required this.diaryId,
    required this.remotePath,
    required this.createdAt,
    this.userId,
    this.cameraPath,
    this.localPath,
  });

  static DateTime _parseDateTime(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }

  factory DiaryImage.fromJson(Map<String, dynamic> json) {
    // Your remote table returns: id,user_id,diary_id,storage_path,created_at
    return DiaryImage(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      diaryId: json['diary_id'] as String,
      remotePath:
          (json['storage_path'] as String?) ??
          (json['remote_path'] as String?) ??
          '',
      cameraPath: json['camera_path'] as String?,
      localPath: json['local_path'] as String?,
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'diary_id': diaryId,

      // keep db column name as storage_path
      'storage_path': remotePath,

      // local-only (not necessarily stored remotely)
      'camera_path': cameraPath,
      'local_path': localPath,
      'remote_path': remotePath,

      'created_at': createdAt.toIso8601String(),
    };
  }

  DiaryImage copyWith({
    String? id,
    String? userId,
    String? diaryId,
    String? remotePath,
    String? cameraPath,
    String? localPath,
    DateTime? createdAt,
  }) {
    return DiaryImage(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      diaryId: diaryId ?? this.diaryId,
      remotePath: remotePath ?? this.remotePath,
      cameraPath: cameraPath ?? this.cameraPath,
      localPath: localPath ?? this.localPath,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
