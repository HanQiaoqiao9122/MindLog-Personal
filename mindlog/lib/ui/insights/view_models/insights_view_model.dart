import 'package:flutter/material.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../core/models/mood.dart';

enum InsightsTab { weekly, monthly }

class WeeklyEmotionPoint {
  final String dayLabel;
  final String dateLabel;
  final String? emoji;
  final double? level;

  const WeeklyEmotionPoint({
    required this.dayLabel,
    required this.dateLabel,
    this.emoji,
    this.level,
  });

  bool get hasData => emoji != null && level != null;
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
  final IDiaryRepository _diaryRepository;

  InsightsViewModel({
    required IDiaryRepository diaryRepository,
  }) : _diaryRepository = diaryRepository;

  InsightsTab _selectedTab = InsightsTab.weekly;

  bool _isLoading = false;
  bool _isInitialized = false;

  int _totalEntries = 0;
  int _recentEntries = 0;
  List<WeeklyEmotionPoint> _weeklyEmotionPoints = const [];

  VoidCallback? _entriesListener;

  InsightsTab get selectedTab => _selectedTab;
  bool get isWeekly => _selectedTab == InsightsTab.weekly;
  bool get isMonthly => _selectedTab == InsightsTab.monthly;

  bool get isLoading => _isLoading;
  int get totalEntries => _totalEntries;
  int get recentEntries => _recentEntries;
  List<WeeklyEmotionPoint> get weeklyEmotionPoints => _weeklyEmotionPoints;

  String get title => 'Insights';
  String get subtitle => 'Your reflection journey analyzed';

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _isLoading = true;
    notifyListeners();

    // 1. 先订阅 repository 的 entriesNotifier
    _entriesListener = () {
      final entries = _diaryRepository.entriesNotifier.value;

      debugPrint('=== Insights notifier update ===');
      debugPrint('entries length: ${entries.length}');
      for (final e in entries) {
        debugPrint(
          'entry -> date=${e.entryDate}, emoji=${e.emoji}, content=${e.content}',
        );
      }

      _applyEntries(entries);
      notifyListeners();
    };

    _diaryRepository.entriesNotifier.addListener(_entriesListener!);

    try {
      // 2. 主动拉一次，repository 内部会顺便刷新 entriesNotifier
      final entries = await _diaryRepository.fetchEntries();

      debugPrint('=== Insights init fetch ===');
      debugPrint('entries length: ${entries.length}');
      for (final e in entries) {
        debugPrint(
          'entry -> date=${e.entryDate}, emoji=${e.emoji}, content=${e.content}',
        );
      }

      _applyEntries(entries);
    } catch (e, st) {
      debugPrint('Insights init error: $e');
      debugPrintStack(stackTrace: st);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applyEntries(List<DiaryEntry> entries) {
    _totalEntries = entries.length;
    _recentEntries = _countRecentEntries(entries);
    _weeklyEmotionPoints = _buildWeeklyEmotionPoints(entries);

    debugPrint('recentEntries = $_recentEntries');
    debugPrint('weekly points length = ${_weeklyEmotionPoints.length}');
    for (final p in _weeklyEmotionPoints) {
      debugPrint(
        'point -> ${p.dayLabel} ${p.dateLabel}, emoji=${p.emoji}, level=${p.level}',
      );
    }
  }

  void switchTab(InsightsTab tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  int _countRecentEntries(List<DiaryEntry> entries) {
    final today = _dateOnly(DateTime.now());
    final startDay = today.subtract(const Duration(days: 6));

    return entries.where((entry) {
      final d = _dateOnly(entry.entryDate);
      return !d.isBefore(startDay) && !d.isAfter(today);
    }).length;
  }

  List<WeeklyEmotionPoint> _buildWeeklyEmotionPoints(List<DiaryEntry> entries) {
    final today = _dateOnly(DateTime.now());
    final startDay = today.subtract(const Duration(days: 6));

    final Map<DateTime, DiaryEntry> entryByDay = {
      for (final entry in entries) _dateOnly(entry.entryDate): entry,
    };

    final List<WeeklyEmotionPoint> result = [];

    for (int i = 0; i < 7; i++) {
      final day = _dateOnly(startDay.add(Duration(days: i)));
      final entry = entryByDay[day];

      debugPrint('date: $day');
      debugPrint('emoji raw: ${entry?.emoji}');

      final emojiKey = entry?.emoji.trim();

      if (entry == null || emojiKey == null || emojiKey.isEmpty) {
        result.add(
          WeeklyEmotionPoint(
            dayLabel: _dayLabel(day),
            dateLabel: '${day.day}',
          ),
        );
        continue;
      }

      final mood = MoodX.fromKey(emojiKey);

      result.add(
        WeeklyEmotionPoint(
          dayLabel: _dayLabel(day),
          dateLabel: '${day.day}',
          emoji: mood.emoji,
          level: mood.weight,
        ),
      );
    }

    return result;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String _dayLabel(DateTime d) {
    switch (d.weekday) {
      case DateTime.monday:
        return 'M';
      case DateTime.tuesday:
        return 'T';
      case DateTime.wednesday:
        return 'W';
      case DateTime.thursday:
        return 'T';
      case DateTime.friday:
        return 'F';
      case DateTime.saturday:
        return 'S';
      case DateTime.sunday:
        return 'S';
      default:
        return '';
    }
  }

  String get weeklyTrendTitle => '1-WEEK EMOTION TREND';

  String get weeklyTrendSummary {
    final valid = _weeklyEmotionPoints.where((e) => e.hasData).toList();
    if (valid.isEmpty) return 'No data';

    final avg =
        valid.map((e) => e.level!).reduce((a, b) => a + b) / valid.length;

    if (avg >= 0.85) return 'Very positive';
    if (avg >= 0.65) return 'Generally positive';
    if (avg >= 0.45) return 'Balanced';
    if (avg >= 0.25) return 'A bit low';
    return 'Needs care';
  }

  String get overallMoodTitle => 'Overall Mood';

  String get overallMoodDescription {
    final valid = _weeklyEmotionPoints.where((e) => e.hasData).toList();
    if (valid.isEmpty) {
      return 'No mood data found in the last 7 days yet. Start writing daily reflections to see your emotional trend.';
    }

    final avg =
        valid.map((e) => e.level!).reduce((a, b) => a + b) / valid.length;

    if (avg >= 0.85) {
      return 'Very positive — Your recent entries reflect strong positive emotions and a steady emotional rhythm.';
    }
    if (avg >= 0.65) {
      return 'Generally positive — Your emotional state looks stable overall, with more uplifting moments than difficult ones.';
    }
    if (avg >= 0.45) {
      return 'Balanced — Your recent emotions show a natural mix of ups and downs, with a fairly steady baseline.';
    }
    if (avg >= 0.25) {
      return 'A bit low — Your recent mood trend suggests some emotional strain. Gentle routines and rest may help.';
    }
    return 'Needs care — Your recent entries show lower emotional energy. Consider slowing down and giving yourself extra support.';
  }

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

  @override
  void dispose() {
    if (_entriesListener != null) {
      _diaryRepository.entriesNotifier.removeListener(_entriesListener!);
    }
    super.dispose();
  }
}