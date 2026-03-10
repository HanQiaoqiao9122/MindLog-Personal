import 'package:flutter/material.dart';

enum InsightsTab { weekly, monthly }

class WeeklyEmotionPoint {
  final String dayLabel;
  final String dateLabel;
  final String emoji;
  final double level; // 0 ~ 1, 越大越靠上

  const WeeklyEmotionPoint({
    required this.dayLabel,
    required this.dateLabel,
    required this.emoji,
    required this.level,
  });
}

class WeeklyHighlightChip {
  final String emoji;
  final String label;

  const WeeklyHighlightChip({
    required this.emoji,
    required this.label,
  });
}

class InsightItem {
  final IconData icon;
  final String text;

  const InsightItem({
    required this.icon,
    required this.text,
  });
}

class SuggestionItem {
  final int index;
  final String text;

  const SuggestionItem({
    required this.index,
    required this.text,
  });
}

class MonthlyInsightItem {
  final String monthTitle;
  final String emoji;
  final int entryCount;
  final int sentimentPercent;
  final bool isLatest;

  const MonthlyInsightItem({
    required this.monthTitle,
    required this.emoji,
    required this.entryCount,
    required this.sentimentPercent,
    this.isLatest = false,
  });
}

class InsightsViewModel extends ChangeNotifier {
  InsightsTab _selectedTab = InsightsTab.weekly;

  InsightsTab get selectedTab => _selectedTab;
  bool get isWeekly => _selectedTab == InsightsTab.weekly;
  bool get isMonthly => _selectedTab == InsightsTab.monthly;

  void switchTab(InsightsTab tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  // =========================
  // Header
  // =========================
  String get title => 'Insights';
  String get subtitle => 'Your reflection journey analyzed';

  int get totalEntries => 8;
  int get recentEntries => 3;

  // =========================
  // Weekly
  // =========================
  String get weeklyTrendTitle => '1-WEEK EMOTION TREND';
  String get weeklyTrendSummary => 'Generally positive';

  String get overallMoodTitle => 'Overall Mood';
  String get overallMoodDescription =>
      'Generally positive — Your emotional state shows healthy variation with a generally stable baseline.';

  List<WeeklyEmotionPoint> get weeklyEmotionPoints => const [
    WeeklyEmotionPoint(dayLabel: 'T', dateLabel: '3', emoji: '😊', level: 0.78),
    WeeklyEmotionPoint(dayLabel: 'W', dateLabel: '4', emoji: '🤩', level: 0.78),
    WeeklyEmotionPoint(dayLabel: 'T', dateLabel: '5', emoji: '😌', level: 0.58),
    WeeklyEmotionPoint(dayLabel: 'F', dateLabel: '6', emoji: '😐', level: 0.58),
    WeeklyEmotionPoint(dayLabel: 'S', dateLabel: '7', emoji: '😐', level: 0.58),
    WeeklyEmotionPoint(dayLabel: 'S', dateLabel: '8', emoji: '😐', level: 0.58),
    WeeklyEmotionPoint(dayLabel: 'M', dateLabel: '9', emoji: '😐', level: 0.58),
  ];

  String get weeklyHighlightTitle => '7-DAY HIGHLIGHT';
  String get weeklyHighlightLabel => 'BEST PERIOD';
  String get weeklyHighlightDateRange => 'Mar 5 – Feb 27';
  String get weeklyHighlightDescription =>
      'This was your most emotionally positive week with an average sentiment of 15%. Your reflections showed consistent growth, resilience, and self-awareness.';

  List<WeeklyHighlightChip> get weeklyHighlightChips => const [
    WeeklyHighlightChip(emoji: '🤩', label: 'Mar 5'),
    WeeklyHighlightChip(emoji: '😊', label: 'Mar 4'),
    WeeklyHighlightChip(emoji: '😌', label: 'Mar 3'),
    WeeklyHighlightChip(emoji: '🥺', label: 'Mar 2'),
    WeeklyHighlightChip(emoji: '😰', label: 'Mar 1'),
    WeeklyHighlightChip(emoji: '😐', label: 'Feb 28'),
    WeeklyHighlightChip(emoji: '😄', label: 'Feb 27'),
  ];

  String get keyInsightsTitle => 'KEY INSIGHTS';

  List<InsightItem> get insightItems => const [
    InsightItem(
      icon: Icons.favorite_border_rounded,
      text:
          'Your entries show a strong pattern of growth mindset, especially when facing challenges.',
    ),
    InsightItem(
      icon: Icons.trending_up_rounded,
      text:
          'You tend to reflect more during weekday evenings, which aligns with better emotional processing.',
    ),
    InsightItem(
      icon: Icons.auto_awesome_outlined,
      text:
          'Walking and nature activities consistently correlate with improved mood in your reflections.',
    ),
  ];

  String get suggestionsTitle => 'AI SUGGESTIONS';

  List<SuggestionItem> get suggestionItems => const [
    SuggestionItem(
      index: 1,
      text:
          'Consider scheduling regular nature walks to maintain emotional balance.',
    ),
    SuggestionItem(
      index: 2,
      text:
          'Continue your evening reflection practice — it\'s working well for you.',
    ),
    SuggestionItem(
      index: 3,
      text:
          'When feeling stuck, try taking a short break or changing your environment.',
    ),
  ];

  // =========================
  // Monthly
  // =========================
  String get monthlyTitle => 'MONTHLY TIMELINE';
  String get monthlyDescription =>
      'Explore your monthly reflection reports. Each month shows your emotional journey and key insights.';

  List<MonthlyInsightItem> get monthlyItems => const [
    MonthlyInsightItem(
      monthTitle: 'February 2026',
      emoji: '😳',
      entryCount: 5,
      sentimentPercent: 10,
      isLatest: true,
    ),
    MonthlyInsightItem(
      monthTitle: 'January 2026',
      emoji: '😳',
      entryCount: 2,
      sentimentPercent: 28,
    ),
    MonthlyInsightItem(
      monthTitle: 'December 2025',
      emoji: '😊',
      entryCount: 1,
      sentimentPercent: 60,
    ),
  ];
}