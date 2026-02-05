class DiaryEntry {
  final String id;
  final String content;

  final String? userId;
  final String? title;
  final String? emoji;
  final List<String>? tags;

  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Supabase: entry_date is DATE (stored as yyyy-mm-dd)
  final DateTime? entryDate;

  /// AI / structured payload (can be null for offline raw text)
  final Map<String, dynamic>? structuredData;

  DiaryEntry({
    required this.id,
    required this.content,
    required this.createdAt,
    this.userId,
    this.title,
    this.emoji,
    this.tags,
    this.updatedAt,
    this.entryDate,
    this.structuredData,
  });

  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;

    if (v is String) {
      // Supabase DATE returns "YYYY-MM-DD"
      // Supabase TIMESTAMPTZ returns ISO string
      final dt = DateTime.tryParse(v);
      return dt;
    }
    return null;
  }

  static List<String>? _parseTags(dynamic v) {
    if (v == null) return null;
    if (v is List) return v.map((e) => e.toString()).toList();
    return null;
  }

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    return DiaryEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      content: json['content'] as String,
      title: json['title'] as String?,
      emoji: json['emoji'] as String?,
      tags: _parseTags(json['tags']),
      createdAt: _parseDateTime(json['created_at']) ?? DateTime.now(),
      updatedAt: _parseDateTime(json['updated_at']),
      entryDate: _parseDateTime(json['entry_date']),
      structuredData: (json['structured_data'] as Map?)
          ?.cast<String, dynamic>(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'content': content,
      'title': title,
      'emoji': emoji,
      'tags': tags,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      // store as ISO; remote DATE will be "YYYY-MM-DD"
      'entry_date': entryDate?.toIso8601String(),
      'structured_data': structuredData,
    };
  }
}
