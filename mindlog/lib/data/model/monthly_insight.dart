import 'package:flutter/foundation.dart';

class EmotionStat {
  final String emoji;
  final int count;
  EmotionStat({required this.emoji, required this.count});

  factory EmotionStat.fromJson(Map<String, dynamic> json) =>
      EmotionStat(emoji: json['emoji'] as String, count: json['count'] as int);
}

class EventStat {
  final String topic; // 统一为 topic
  final int count;
  EventStat({required this.topic, required this.count});

  factory EventStat.fromJson(Map<String, dynamic> json) => EventStat(
    // 严格对应 Edge Function 存入的 'topic' key
    topic: (json['topic'] ?? '其他') as String,
    count: (json['count'] ?? 0) as int,
  );
}

class MonthlyInsight {
  final String id;
  final DateTime monthYear;
  final int totalEntries;
  final double avgSentiment;
  final int uniqueEmotionCount;
  final List<EmotionStat> frequentEmotions;
  final List<EventStat> topEvents;
  final List<Map<String, dynamic>> highlights;
  final List<Map<String, dynamic>> deepReflections;
  final String? monthlyPatterns;

  const MonthlyInsight({
    required this.id,
    required this.monthYear,
    required this.totalEntries,
    required this.avgSentiment,
    required this.uniqueEmotionCount,
    this.frequentEmotions = const [],
    this.topEvents = const [],
    this.highlights = const [],
    this.deepReflections = const [],
    this.monthlyPatterns,
  });

  factory MonthlyInsight.fromJson(Map<String, dynamic> json) {
    return MonthlyInsight(
      id: json['id'] as String,
      monthYear: DateTime.tryParse(json['month_year'] ?? '') ?? DateTime.now(),
      totalEntries: (json['total_entries'] ?? 0) as int,
      avgSentiment: (json['avg_sentiment'] as num?)?.toDouble() ?? 0.0,
      uniqueEmotionCount: (json['unique_emotion_count'] ?? 0) as int,
      frequentEmotions:
          (json['frequent_emotions'] as List?)
              ?.map((e) => EmotionStat.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      topEvents:
          (json['top_events'] as List?)
              ?.map((t) => EventStat.fromJson(Map<String, dynamic>.from(t)))
              .toList() ??
          [],
      highlights:
          (json['highlights'] as List?)?.cast<Map<String, dynamic>>() ?? [],
      // 组员后端传的是 reflections，数据库存的是 deep_reflections，此处按数据库字段名取
      deepReflections:
          (json['deep_reflections'] as List?)?.cast<Map<String, dynamic>>() ??
          [],
      monthlyPatterns: json['monthly_patterns'] as String?,
    );
  }
}
