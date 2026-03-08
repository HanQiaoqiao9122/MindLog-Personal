class EmotionPoint {
  final DateTime? date;
  final String?
  moodCode; // HAPPY / GOOD / NEUTRAL / SAD / DISTRESSED / ANGRY / TIRED
  final String? emoji; // 😊 / 🙂 / 😐 / ☹️ / 😟 / 😡 / 😴
  final String? label; // happy / good / neutral / ...

  const EmotionPoint({this.date, this.moodCode, this.emoji, this.label});

  static DateTime? _parseDate(dynamic v) {
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  factory EmotionPoint.fromJson(Map<String, dynamic> json) {
    return EmotionPoint(
      date: _parseDate(json['date']),
      moodCode: json['mood_code'] as String?,
      emoji: json['emoji'] as String?,
      label: json['label'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date?.toIso8601String().split('T').first,
      'mood_code': moodCode,
      'emoji': emoji,
      'label': label,
    };
  }
}

class InsightSnapshot {
  final String id;
  final String? period; // last_7_days / monthly
  final DateTime? startDate;
  final DateTime? endDate;

  final int? totalEntries;

  // last_7_days
  final int? last7DaysCount;
  final List<EmotionPoint> last7DaysEmotions;

  // shared AI blocks
  final String? overallMoodWord; // e.g. "Calmer"
  final String?
  overallMoodText; // e.g. "You seemed more emotionally stable this week."
  final List<String> keyInsights; // AI may generate 1-3 insights
  final List<String> aiSuggestions; // AI may generate 1-3 suggestions

  // 7-day highlight / best period card
  final DateTime? bestPeriodStartDate;
  final DateTime? bestPeriodEndDate;
  final String? bestPeriodSummary;

  // monthly
  final String? monthlySummary;

  final DateTime createdAt;

  const InsightSnapshot({
    required this.id,
    required this.createdAt,
    this.period,
    this.startDate,
    this.endDate,
    this.totalEntries,
    this.last7DaysCount,
    this.last7DaysEmotions = const [],
    this.overallMoodWord,
    this.overallMoodText,
    this.keyInsights = const [],
    this.aiSuggestions = const [],
    this.bestPeriodStartDate,
    this.bestPeriodEndDate,
    this.bestPeriodSummary,
    this.monthlySummary,
  });

  static DateTime? _parseDate(dynamic v) {
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  static List<EmotionPoint> _parseEmotions(dynamic v) {
    if (v is! List) return const [];
    return v
        .whereType<Map>()
        .map((e) => EmotionPoint.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static List<String> _parseStringList(dynamic v) {
    if (v is! List) return const [];
    return v.map((e) => e.toString()).toList();
  }

  factory InsightSnapshot.fromJson(Map<String, dynamic> json) {
    return InsightSnapshot(
      id: json['id'] as String,
      period: json['period'] as String?,
      startDate: _parseDate(json['start_date']),
      endDate: _parseDate(json['end_date']),
      totalEntries: json['total_entries'] as int?,
      last7DaysCount: json['last_7_days_count'] as int?,
      last7DaysEmotions: _parseEmotions(json['last_7_days_emotions']),
      overallMoodWord: json['overall_mood_word'] as String?,
      overallMoodText: json['overall_mood_text'] as String?,
      keyInsights: _parseStringList(json['key_insights']),
      aiSuggestions: _parseStringList(json['ai_suggestions']),
      bestPeriodStartDate: _parseDate(json['best_period_start_date']),
      bestPeriodEndDate: _parseDate(json['best_period_end_date']),
      bestPeriodSummary: json['best_period_summary'] as String?,
      monthlySummary: json['monthly_summary'] as String?,
      createdAt: _parseDate(json['created_at']) ?? DateTime.now(),
    );
  }

  bool get isLast7Days => period == 'last_7_days';
  bool get isMonthly => period == 'monthly';

  bool get hasBestPeriodCard =>
      bestPeriodStartDate != null &&
      bestPeriodEndDate != null &&
      (bestPeriodSummary?.trim().isNotEmpty ?? false);
}
