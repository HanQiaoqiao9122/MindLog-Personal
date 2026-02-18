class DiaryImage {
  final String id;
  final String userId;
  final String diaryId;
  final String storagePath;
  final DateTime createdAt;

  DiaryImage({
    required this.id,
    required this.userId,
    required this.diaryId,
    required this.storagePath,
    required this.createdAt,
  });

  static DateTime _parseDateTime(dynamic v) {
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }

  factory DiaryImage.fromJson(Map<String, dynamic> json) {
    return DiaryImage(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      diaryId: json['diary_id'] as String,
      storagePath: json['storage_path'] as String,
      createdAt: _parseDateTime(json['created_at']),
    );
  }
}
