class DiaryEntry {
  final String id;
  final String content;
  final DateTime createdAt;
  final Map<String, dynamic>? structuredData;

  DiaryEntry({
    required this.id,
    required this.content,
    required this.createdAt,
    this.structuredData,
  });

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    return DiaryEntry(
      id: json['id'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      structuredData: json['structured_data'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'structured_data': structuredData,
    };
  }
}
