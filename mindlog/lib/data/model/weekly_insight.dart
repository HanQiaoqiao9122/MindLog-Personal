class WeeklyInsight {
  final String id;
  final DateTime? startDate;
  final DateTime? endDate;

  final int? habitStreak;
  final int? totalDays;
  final String? weeklyAiInsights;
  final String? encouragement;
  final String? sentimentOverall;
  final Map<String, dynamic>? neuralPatterns;

  final DateTime createdAt;

  WeeklyInsight({
    required this.id,
    required this.createdAt,
    this.startDate,
    this.endDate,
    this.habitStreak,
    this.totalDays,
    this.weeklyAiInsights,
    this.encouragement,
    this.sentimentOverall,
    this.neuralPatterns,
  });

  static DateTime? _parse(dynamic v) =>
      v is String ? DateTime.tryParse(v) : (v is DateTime ? v : null);

  factory WeeklyInsight.fromJson(Map<String, dynamic> json) {
    return WeeklyInsight(
      id: json['id'] as String,
      startDate: _parse(json['start_date']),
      endDate: _parse(json['end_date']),
      habitStreak: json['habit_streak'] as int?,
      totalDays: json['total_days'] as int?,
      weeklyAiInsights: json['weekly_ai_insights'] as String?,
      encouragement: json['encouragement'] as String?,
      sentimentOverall: json['sentiment_overall'] as String?,
      neuralPatterns: (json['neural_patterns'] as Map?)
          ?.cast<String, dynamic>(),
      createdAt: _parse(json['created_at']) ?? DateTime.now(),
    );
  }
}
