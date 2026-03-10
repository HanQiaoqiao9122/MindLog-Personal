// lib/data/model/diary_image.dart

class DiaryImage {
  final String id;
  final String? userId;

  /// Remote diary id (Supabase diaries.id)
  final String diaryId;

  /// Supabase Storage path stored in remote DB column `storage_path`
  final String remotePath;

  /// Original picker path (optional, local-only)
  final String? cameraPath;

  /// App local cached file path (UI should use this)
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

  /// UI should prefer local path.
  String? get displayPath =>
      (localPath != null && localPath!.isNotEmpty) ? localPath : null;

  static DateTime _parseDateTime(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }

  factory DiaryImage.fromJson(Map<String, dynamic> json) {
    return DiaryImage(
      id: (json['id'] as String?) ?? '',
      userId: json['user_id'] as String?,
      diaryId: (json['diary_id'] as String?) ?? '',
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
      'storage_path': remotePath,
      'remote_path': remotePath,
      'camera_path': cameraPath,
      'local_path': localPath,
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
