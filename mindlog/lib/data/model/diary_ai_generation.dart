// lib/data/model/diary_ai_generation.dart

class DiaryAIGeneration {
  final String id;
  final String? userId;

  final String diaryId;
  final DateTime entryDate;

  final String title;
  final String generatedBody;

  final Map<String, dynamic>? usedPreference;
  final Map<String, dynamic>? structuredPatch;

  /// ai_count after this generation (1..3)
  final int aiCountAfter;

  final DateTime createdAt;

  DiaryAIGeneration({
    required this.id,
    required this.diaryId,
    required this.entryDate,
    required this.title,
    required this.generatedBody,
    required this.aiCountAfter,
    required this.createdAt,
    this.userId,
    this.usedPreference,
    this.structuredPatch,
  });

  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  /// Supabase DATE: "YYYY-MM-DD" -> DateTime(dateOnly)
  static DateTime _parseEntryDate(dynamic v) {
    final dt = _parseDateTime(v);
    if (dt != null) return DateTime(dt.year, dt.month, dt.day);

    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  factory DiaryAIGeneration.fromJson(Map<String, dynamic> json) {
    return DiaryAIGeneration(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      diaryId: json['diary_id'] as String,
      entryDate: _parseEntryDate(json['entry_date']),
      title: (json['title'] as String?) ?? '',
      generatedBody: (json['generated_body'] as String?) ?? '',
      usedPreference: (json['used_preference'] as Map?)
          ?.cast<String, dynamic>(),
      structuredPatch: (json['structured_patch'] as Map?)
          ?.cast<String, dynamic>(),
      aiCountAfter: (json['ai_count_after'] is int)
          ? (json['ai_count_after'] as int)
          : int.tryParse('${json['ai_count_after']}') ?? 0,
      createdAt: _parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'diary_id': diaryId,
      'entry_date': _toDateOnlyString(entryDate),
      'title': title,
      'generated_body': generatedBody,
      'used_preference': usedPreference,
      'structured_patch': structuredPatch,
      'ai_count_after': aiCountAfter,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static String _toDateOnlyString(DateTime d) {
    final yyyy = d.year.toString().padLeft(4, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }
}
