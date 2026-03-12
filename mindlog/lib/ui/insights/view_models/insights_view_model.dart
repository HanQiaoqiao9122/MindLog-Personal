import 'package:flutter/material.dart';
import 'package:mindlog/data/repositories/insights_repository.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/model/insight_snapshot.dart';
import '../../../data/model/monthly_insight.dart';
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
  final InsightsRepository _insightsRepository;

  InsightsViewModel({
    required IDiaryRepository diaryRepository,
    required InsightsRepository insightsRepository,
  })  : _diaryRepository = diaryRepository,
        _insightsRepository = insightsRepository;

  InsightsTab _selectedTab = InsightsTab.weekly;

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  int _totalEntries = 0;
  int _recentEntries = 0;
  List<WeeklyEmotionPoint> _weeklyEmotionPoints = const [];

  InsightSnapshot? _weeklySnapshot;
  MonthlyInsight? _monthlySnapshot;

  VoidCallback? _entriesListener;
  VoidCallback? _weeklyListener;
  VoidCallback? _monthlyListener;

  InsightsTab get selectedTab => _selectedTab;
  bool get isWeekly => _selectedTab == InsightsTab.weekly;
  bool get isMonthly => _selectedTab == InsightsTab.monthly;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalEntries => _totalEntries;
  int get recentEntries => _recentEntries;
  List<WeeklyEmotionPoint> get weeklyEmotionPoints => _weeklyEmotionPoints;

  InsightSnapshot? get weeklySnapshot => _weeklySnapshot;
  MonthlyInsight? get monthlySnapshot => _monthlySnapshot;

  String get title => 'Insights';
  String get subtitle => 'Your reflection journey analyzed';

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _isLoading = true;
    notifyListeners();

    _entriesListener = () {
      final diaryEntries = _diaryRepository.entriesNotifier.value;
      _applyEntries(diaryEntries);
      notifyListeners();
    };

    _weeklyListener = () {
      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      notifyListeners();
    };

    _monthlyListener = () {
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
      notifyListeners();
    };

    _diaryRepository.entriesNotifier.addListener(_entriesListener!);
    _insightsRepository.weeklyNotifier.addListener(_weeklyListener!);
    _insightsRepository.monthlyNotifier.addListener(_monthlyListener!);

    try {
      final entries = await _diaryRepository.fetchEntries();
      _applyEntries(entries);

      await _insightsRepository.loadAll();
      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
    } catch (e, st) {
      debugPrint('Insights init error: $e');
      debugPrintStack(stackTrace: st);
      _errorMessage = 'Failed to load insights.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    try {
      _errorMessage = null;
      _isLoading = true;
      notifyListeners();

      final entries = await _diaryRepository.fetchEntries();
      _applyEntries(entries);

      await _insightsRepository.loadAll();
      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
    } catch (e, st) {
      debugPrint('Insights refresh error: $e');
      debugPrintStack(stackTrace: st);
      _errorMessage = 'Failed to refresh insights.';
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
    final startDay = _shiftDate(today, -6);

    return entries.where((entry) {
      final d = _dateOnly(entry.entryDate);
      return !d.isBefore(startDay) && !d.isAfter(today);
    }).length;
  }

  List<WeeklyEmotionPoint> _buildWeeklyEmotionPoints(List<DiaryEntry> entries) {
    final today = _dateOnly(DateTime.now());
    final startDay = _shiftDate(today, -6);

    final Map<DateTime, DiaryEntry> entryByDay = {
      for (final entry in entries) _dateOnly(entry.entryDate): entry,
    };

    final List<WeeklyEmotionPoint> result = [];

    for (int i = 0; i < 7; i++) {
      final day = _shiftDate(startDay, i);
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

  DateTime _shiftDate(DateTime base, int days) {
    return DateTime(base.year, base.month, base.day + days);
  }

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

  String get weeklyTrendSummary => _weeklySnapshot?.overallMoodWord ??'';

  String get overallMoodTitle => 'Overall Mood';

String get overallMoodDescription =>
    (_weeklySnapshot?.overallMoodWord ?? '') + ' - ' +
    (_weeklySnapshot?.overallMoodText ?? '');

  String get weeklyHighlightTitle => '7-DAY HIGHLIGHT';
  String get weeklyHighlightLabel => 'BEST PERIOD';

  String get weeklyHighlightDateRange {
    final s = _weeklySnapshot?.bestPeriodStartDate;
    final e = _weeklySnapshot?.bestPeriodEndDate;
    if (s == null || e == null) return '';
    return '${_formatMonthDay(s)} – ${_formatMonthDay(e)}';
  }

  String get weeklyHighlightDescription {
    final text = _weeklySnapshot?.bestPeriodSummary?.trim();
    if (text != null && text.isNotEmpty) return text;
    return 'This was your most emotionally positive week with an average sentiment of 15%. Your reflections showed consistent growth, resilience, and self-awareness.';
  }

  List<WeeklyHighlightChip> get weeklyHighlightChips {
    final snapshot = _weeklySnapshot;
    if (snapshot == null ||
        snapshot.bestPeriodStartDate == null ||
        snapshot.bestPeriodEndDate == null) {
      return const [
        WeeklyHighlightChip(emoji: '🤩', label: 'Mar 5'),
        WeeklyHighlightChip(emoji: '😊', label: 'Mar 4'),
        WeeklyHighlightChip(emoji: '😌', label: 'Mar 3'),
        WeeklyHighlightChip(emoji: '🥺', label: 'Mar 2'),
        WeeklyHighlightChip(emoji: '😰', label: 'Mar 1'),
        WeeklyHighlightChip(emoji: '😐', label: 'Feb 28'),
        WeeklyHighlightChip(emoji: '😄', label: 'Feb 27'),
      ];
    }

    final start = _dateOnly(snapshot.bestPeriodStartDate!);
    final end = _dateOnly(snapshot.bestPeriodEndDate!);

    final chips = <WeeklyHighlightChip>[];

    for (final p in _weeklyEmotionPoints) {
      final day = _findDayFromPoint(p);
      if (day == null) continue;
      if (day.isBefore(start) || day.isAfter(end)) continue;
      if (p.emoji == null || p.emoji!.isEmpty) continue;

      chips.add(
        WeeklyHighlightChip(
          emoji: p.emoji!,
          label: _formatMonthDay(day),
        ),
      );
    }

    return chips;
  }

  String get keyInsightsTitle => 'KEY INSIGHTS';

  List<InsightItem> get insightItems {
    final raw = _weeklySnapshot?.keyInsights ?? const [];
    if (raw.isEmpty) {
      return const [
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
    }

    return raw.asMap().entries.map((entry) {
      return InsightItem(
        icon: _insightIconByIndex(entry.key),
        text: entry.value,
      );
    }).toList();
  }

  String get suggestionsTitle => 'AI SUGGESTIONS';

  List<SuggestionItem> get suggestionItems {
    final raw = _weeklySnapshot?.aiSuggestions ?? const [];
    if (raw.isEmpty) {
      return const [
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
    }

    return raw.asMap().entries.map((entry) {
      return SuggestionItem(
        index: entry.key + 1,
        text: entry.value,
      );
    }).toList();
  }

  String get monthlyTitle => 'MONTHLY TIMELINE';

  String get monthlyDescription =>
      'Explore your monthly reflection reports. Each month shows your emotional journey and key insights.';

  List<MonthlyInsightItem> get monthlyItems {
    final monthly = _monthlySnapshot;
    if (monthly == null) {
      return const [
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

    return const [];
  }

  IconData _insightIconByIndex(int index) {
    const icons = [
      Icons.favorite_border_rounded,
      Icons.trending_up_rounded,
      Icons.auto_awesome_outlined,
    ];
    return icons[index % icons.length];
  }

  DateTime? _findDayFromPoint(WeeklyEmotionPoint point) {
    final today = _dateOnly(DateTime.now());
    final startDay = _shiftDate(today, -6);

    for (int i = 0; i < 7; i++) {
      final day = _shiftDate(startDay, i);
      if (point.dateLabel == '${day.day}' && point.dayLabel == _dayLabel(day)) {
        return day;
      }
    }
    return null;
  }

  String _formatMonthDay(DateTime d) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month]} ${d.day}';
  }

  @override
  void dispose() {
    if (_entriesListener != null) {
      _diaryRepository.entriesNotifier.removeListener(_entriesListener!);
    }
    if (_weeklyListener != null) {
      _insightsRepository.weeklyNotifier.removeListener(_weeklyListener!);
    }
    if (_monthlyListener != null) {
      _insightsRepository.monthlyNotifier.removeListener(_monthlyListener!);
    }
    super.dispose();
  }
}