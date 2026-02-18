class UserPreferences {
  final String userId;

  final String? aiTone; // neutral/empathetic/analytical/enthusiastic
  final String? writingStyle; // better_self/first_person/observer/...
  final String?
  handleUnclear; // only_what_i_say/lightly_fill_gaps/polish_like_a_diary
  final List<String>? emphasis; // ['events','emotions','growth',...]
  final String? insightDepth; // summary_only/identify_patterns/growth_guidance
  final DateTime? updatedAt;

  UserPreferences({
    required this.userId,
    this.aiTone,
    this.writingStyle,
    this.handleUnclear,
    this.emphasis,
    this.insightDepth,
    this.updatedAt,
  });

  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  static List<String>? _parseList(dynamic v) {
    if (v == null) return null;
    if (v is List) return v.map((e) => e.toString()).toList();
    return null;
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      userId: json['user_id'] as String,
      aiTone: json['ai_tone'] as String?,
      writingStyle: json['writing_style'] as String?,
      handleUnclear: json['handle_unclear'] as String?,
      emphasis: _parseList(json['emphasis']),
      insightDepth: json['insight_depth'] as String?,
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'ai_tone': aiTone,
      'writing_style': writingStyle,
      'handle_unclear': handleUnclear,
      'emphasis': emphasis,
      'insight_depth': insightDepth,
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  /// This is what you will store into diaries.used_preference when calling AI upsert.
  Map<String, dynamic> toUsedPreferenceJson() {
    return {
      'ai_tone': aiTone,
      'writing_style': writingStyle,
      'handle_unclear': handleUnclear,
      'emphasis': emphasis,
      'insight_depth': insightDepth,
    };
  }
}
